/**
 * Chapter Cloud Functions entry point.
 *
 * Phase 3: catalog callables (search, ISBN lookup, work/author/series details,
 * trending). Phase 8: deleteAccount.
 */
import { initializeApp } from "firebase-admin/app";

initializeApp();

export {
  catalogGetAuthor,
  catalogGetCovers,
  catalogGetSeries,
  catalogGetWork,
  catalogLookupIsbn,
  catalogSearch,
  catalogTrending,
} from "./catalog/callables";
export { deleteAccount, sweepDeletedAccounts } from "./account/deleteAccount";
export {
  spotifyBeginLink,
  spotifyDisconnect,
  spotifyListPlaylists,
  spotifyNowPlaying,
  spotifyOAuthCallback,
  spotifyPause,
  spotifyPlay,
  spotifyStatus,
} from "./spotify/callables";
