export interface DeleteAccountDeps {
  getUserFromToken: (token: string) => Promise<{ id: string } | null>;
  deleteUserById: (userId: string) => Promise<{ error?: string | null }>;
}

export const corsHeaders: Record<string, string> = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function jsonResponse(body: Record<string, unknown>, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      'Content-Type': 'application/json',
    },
  });
}

/**
 * Handles PlanB account deletion requests.
 *
 * Security invariants:
 * - Never accepts a user_id from the request body; always resolves the caller
 *   from the verified Bearer JWT via `getUserFromToken`.
 * - Requires explicit `{ "confirm": "DELETE" }` payload.
 * - Deletes the user in `auth.users`, which cascades across `profiles`,
 *   `labels`, `task_series`, `tasks`, `todos`, and `dump_tasks`.
 */
export async function handleDeleteAccountRequest(
  req: Request,
  deps: DeleteAccountDeps,
): Promise<Response> {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { status: 200, headers: corsHeaders });
  }

  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed' }, 405);
  }

  const authHeader = req.headers.get('Authorization') ?? '';
  const match = /^Bearer\s+(.+)$/i.exec(authHeader.trim());
  if (!match || !match[1]) {
    return jsonResponse({ error: 'Missing bearer token' }, 401);
  }

  const token = match[1].trim();
  const user = await deps.getUserFromToken(token);
  if (!user || !user.id) {
    return jsonResponse({ error: 'Invalid or expired session' }, 401);
  }

  let parsedBody: unknown;
  try {
    parsedBody = await req.json();
  } catch {
    return jsonResponse({ error: 'Invalid JSON body' }, 400);
  }

  const confirm =
    parsedBody && typeof parsedBody === 'object' && 'confirm' in parsedBody
      ? (parsedBody as { confirm?: unknown }).confirm
      : null;

  if (confirm !== 'DELETE') {
    return jsonResponse(
      { error: 'Confirmation text must equal DELETE' },
      400,
    );
  }

  const result = await deps.deleteUserById(user.id);
  if (result.error) {
    return jsonResponse(
      { error: 'Failed to delete user account' },
      500,
    );
  }

  return jsonResponse({ deleted: true }, 200);
}
