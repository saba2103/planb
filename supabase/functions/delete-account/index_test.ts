import {
  assertEquals,
} from 'jsr:@std/assert@1';
import {
  type DeleteAccountDeps,
  handleDeleteAccountRequest,
} from './handler.ts';

function makeDeps(overrides: Partial<DeleteAccountDeps> = {}): {
  deps: DeleteAccountDeps;
  deletedUserIds: string[];
} {
  const deletedUserIds: string[] = [];
  const deps: DeleteAccountDeps = {
    getUserFromToken: async (token: string) =>
      token === 'valid-jwt'
        ? { id: '10000000-0000-4000-8000-00000000000a' }
        : null,
    deleteUserById: async (userId: string) => {
      deletedUserIds.push(userId);
      return { error: null };
    },
    ...overrides,
  };
  return { deps, deletedUserIds };
}

Deno.test('OPTIONS returns CORS preflight 200', async () => {
  const { deps } = makeDeps();
  const res = await handleDeleteAccountRequest(
    new Request('https://example.com/delete-account', { method: 'OPTIONS' }),
    deps,
  );
  assertEquals(res.status, 200);
  assertEquals(res.headers.get('Access-Control-Allow-Origin'), '*');
});

Deno.test('rejects non-POST methods with 405', async () => {
  const { deps } = makeDeps();
  const res = await handleDeleteAccountRequest(
    new Request('https://example.com/delete-account', { method: 'GET' }),
    deps,
  );
  assertEquals(res.status, 405);
});

Deno.test('rejects missing Authorization header with 401', async () => {
  const { deps, deletedUserIds } = makeDeps();
  const res = await handleDeleteAccountRequest(
    new Request('https://example.com/delete-account', {
      method: 'POST',
      body: JSON.stringify({ confirm: 'DELETE' }),
    }),
    deps,
  );
  assertEquals(res.status, 401);
  assertEquals(deletedUserIds.length, 0);
});

Deno.test('rejects invalid JWT with 401', async () => {
  const { deps, deletedUserIds } = makeDeps();
  const res = await handleDeleteAccountRequest(
    new Request('https://example.com/delete-account', {
      method: 'POST',
      headers: { Authorization: 'Bearer expired-or-bad-token' },
      body: JSON.stringify({ confirm: 'DELETE' }),
    }),
    deps,
  );
  assertEquals(res.status, 401);
  assertEquals(deletedUserIds.length, 0);
});

Deno.test('rejects missing or wrong confirmation text with 400', async () => {
  const { deps, deletedUserIds } = makeDeps();
  const res = await handleDeleteAccountRequest(
    new Request('https://example.com/delete-account', {
      method: 'POST',
      headers: { Authorization: 'Bearer valid-jwt' },
      body: JSON.stringify({ confirm: 'delete' }),
    }),
    deps,
  );
  assertEquals(res.status, 400);
  assertEquals(deletedUserIds.length, 0);
});

Deno.test('deletes only the authenticated JWT user and returns 200', async () => {
  const { deps, deletedUserIds } = makeDeps();
  const res = await handleDeleteAccountRequest(
    new Request('https://example.com/delete-account', {
      method: 'POST',
      headers: {
        Authorization: 'Bearer valid-jwt',
        'Content-Type': 'application/json',
      },
      // Any spoofed user_id in the body must be ignored.
      body: JSON.stringify({
        confirm: 'DELETE',
        user_id: '20000000-0000-4000-8000-00000000000b',
      }),
    }),
    deps,
  );
  assertEquals(res.status, 200);
  assertEquals(await res.json(), { deleted: true });
  assertEquals(deletedUserIds, ['10000000-0000-4000-8000-00000000000a']);
});

Deno.test('returns 500 if admin deleteUser fails', async () => {
  const { deps } = makeDeps({
    deleteUserById: async () => ({ error: 'Database error' }),
  });
  const res = await handleDeleteAccountRequest(
    new Request('https://example.com/delete-account', {
      method: 'POST',
      headers: { Authorization: 'Bearer valid-jwt' },
      body: JSON.stringify({ confirm: 'DELETE' }),
    }),
    deps,
  );
  assertEquals(res.status, 500);
});
