import { createClient } from 'jsr:@supabase/supabase-js@2';
import { handleDeleteAccountRequest } from './handler.ts';

Deno.serve(async (req: Request): Promise<Response> => {
  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');

  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return new Response(
      JSON.stringify({ error: 'Server environment is misconfigured' }),
      {
        status: 500,
        headers: { 'Content-Type': 'application/json' },
      },
    );
  }

  const authClient = createClient(supabaseUrl, anonKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const adminClient = createClient(supabaseUrl, serviceRoleKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  return await handleDeleteAccountRequest(req, {
    getUserFromToken: async (token: string) => {
      const { data, error } = await authClient.auth.getUser(token);
      if (error || !data.user) {
        return null;
      }
      return { id: data.user.id };
    },
    deleteUserById: async (userId: string) => {
      const { error } = await adminClient.auth.admin.deleteUser(userId);
      return { error: error?.message ?? null };
    },
  });
});
