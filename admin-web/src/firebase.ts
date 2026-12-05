import { initializeApp, type FirebaseApp } from "firebase/app";
import {
  initializeAppCheck,
  ReCaptchaEnterpriseProvider,
} from "firebase/app-check";
import {
  connectAuthEmulator,
  getAuth,
  GoogleAuthProvider,
  onIdTokenChanged,
  signInWithPopup,
  signOut as fbSignOut,
  type Auth,
  type User,
} from "firebase/auth";
import {
  connectFunctionsEmulator,
  getFunctions,
  httpsCallable,
  type Functions,
} from "firebase/functions";

import { ApiError, type Caller } from "./api";

/** Must match functions/src/shared/region.ts. */
export const FUNCTIONS_REGION = "asia-south1";

const env = import.meta.env;
export const useEmulators = env.VITE_USE_EMULATORS === "true";

export interface Firebase {
  app: FirebaseApp;
  auth: Auth;
  functions: Functions;
}

/** The env values the site can't start without, that are missing. */
export function missingConfig(): string[] {
  const needed = [
    "VITE_FIREBASE_API_KEY",
    "VITE_FIREBASE_AUTH_DOMAIN",
    "VITE_FIREBASE_PROJECT_ID",
    "VITE_FIREBASE_APP_ID",
    ...(useEmulators ? [] : ["VITE_RECAPTCHA_ENTERPRISE_SITE_KEY"]),
  ];
  return needed.filter((k) => !env[k]);
}

export function startFirebase(): Firebase {
  const app = initializeApp({
    apiKey: env.VITE_FIREBASE_API_KEY,
    authDomain: env.VITE_FIREBASE_AUTH_DOMAIN,
    projectId: env.VITE_FIREBASE_PROJECT_ID,
    appId: env.VITE_FIREBASE_APP_ID,
  });
  const auth = getAuth(app);
  const functions = getFunctions(app, FUNCTIONS_REGION);
  if (useEmulators) {
    // Ports from firebase.json. The emulated functions don't enforce App Check.
    connectAuthEmulator(auth, "http://127.0.0.1:9099", {
      disableWarnings: true,
    });
    connectFunctionsEmulator(functions, "127.0.0.1", 5001);
  } else {
    initializeAppCheck(app, {
      provider: new ReCaptchaEnterpriseProvider(
        env.VITE_RECAPTCHA_ENTERPRISE_SITE_KEY,
      ),
      isTokenAutoRefreshEnabled: true,
    });
  }
  return { app, auth, functions };
}

/**
 * Turns `functions/permission-denied` into `permission-denied`, and drops the
 * HTTP status the SDK adds to the server's message.
 */
export function toApiError(error: unknown): ApiError {
  const e = error as { code?: unknown; message?: unknown };
  const code =
    typeof e?.code === "string"
      ? e.code.replace(/^functions\//, "")
      : "unknown";
  // The SDK appends the HTTP status, e.g. "… instead. [409]".
  const message =
    typeof e?.message === "string" ? e.message.replace(/\s\[\d{3}\]$/, "") : "";
  const details = (error as { details?: unknown } | null)?.details;
  return new ApiError(code, message, details);
}

export function callerFor(functions: Functions): Caller {
  return async (name, data) => {
    try {
      const res = await httpsCallable(functions, name, { timeout: 30_000 })(
        data,
      );
      return res.data;
    } catch (error) {
      throw toApiError(error);
    }
  };
}

export function signIn(auth: Auth): Promise<unknown> {
  return signInWithPopup(auth, new GoogleAuthProvider());
}

export function signOut(auth: Auth): Promise<void> {
  return fbSignOut(auth);
}

/**
 * Calls [listener] with the user and their token claims on every sign-in,
 * sign-out and token refresh. The first check forces a fresh token, so a
 * claim granted since the last sign-in shows (as the app does).
 */
export function watchUser(
  auth: Auth,
  listener: (user: User | null, claims: Record<string, unknown> | null) => void,
): () => void {
  let refreshed = false;
  return onIdTokenChanged(auth, async (user) => {
    if (!user) {
      refreshed = false;
      listener(null, null);
      return;
    }
    try {
      const token = await user.getIdTokenResult(!refreshed);
      refreshed = true;
      listener(user, token.claims);
    } catch {
      listener(user, {});
    }
  });
}
