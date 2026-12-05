/** Who may use the site: nobody signed in, a reader, or a Chapter admin. */
export type Access = "signedOut" | "notAdmin" | "admin";

/**
 * [claims] are the signed-in user's ID-token claims (null when signed out).
 * Only `admin: true` exactly, as set by functions/scripts/set-admin.mjs,
 * counts. The server checks again on every call; this only decides what to
 * show.
 */
export function accessFor(claims: Record<string, unknown> | null): Access {
  if (claims === null) return "signedOut";
  return claims.admin === true ? "admin" : "notAdmin";
}
