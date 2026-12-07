import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { after, before, beforeEach, test } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  collection,
  doc,
  getDocs,
  serverTimestamp,
  setDoc,
  Timestamp,
} from 'firebase/firestore';

const projectId = 'demo-wallet-unsaac-rules';
let testEnvironment;

before(async () => {
  testEnvironment = await initializeTestEnvironment({
    projectId,
    firestore: {
      rules: await readFile(new URL('./firestore.rules', import.meta.url), 'utf8'),
    },
  });
});

beforeEach(async () => {
  await testEnvironment.clearFirestore();
});

after(async () => {
  await testEnvironment.cleanup();
});

function validMovement(uid, overrides = {}) {
  return {
    title: 'Pasajes al campus',
    category: 'Transporte',
    amount: 12.5,
    type: 'expense',
    date: Timestamp.fromDate(new Date('2026-11-06T12:00:00Z')),
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    createdBy: uid,
    ...overrides,
  };
}

test('el usuario dueño puede crear su movimiento', async () => {
  const uid = 'user-a';
  const database = testEnvironment.authenticatedContext(uid).firestore();
  await assertSucceeds(
    setDoc(
      doc(database, `users/${uid}/transactions/tx-1`),
      validMovement(uid),
    ),
  );
});

test('otro usuario no puede leer la colección del dueño', async () => {
  const ownerDatabase = testEnvironment.authenticatedContext('user-a').firestore();
  await assertSucceeds(
    setDoc(
      doc(ownerDatabase, 'users/user-a/transactions/tx-1'),
      validMovement('user-a'),
    ),
  );

  const otherDatabase = testEnvironment.authenticatedContext('user-b').firestore();
  await assertFails(
    getDocs(collection(otherDatabase, 'users/user-a/transactions')),
  );
});

test('rechaza un monto negativo', async () => {
  const uid = 'user-a';
  const database = testEnvironment.authenticatedContext(uid).firestore();
  await assertFails(
    setDoc(
      doc(database, `users/${uid}/transactions/negative`),
      validMovement(uid, { amount: -1 }),
    ),
  );
});

test('rechaza un tipo de movimiento desconocido', async () => {
  const uid = 'user-a';
  const database = testEnvironment.authenticatedContext(uid).firestore();
  await assertFails(
    setDoc(
      doc(database, `users/${uid}/transactions/unknown-type`),
      validMovement(uid, { type: 'transfer' }),
    ),
  );
});
