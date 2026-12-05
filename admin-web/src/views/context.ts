import type { AdminApi } from "../api";
import type { Route } from "../routes";

/** What every screen gets. */
export interface ViewContext {
  api: AdminApi;
  go(route: Route): void;
}
