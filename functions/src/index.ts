/**
 * Chapter Cloud Functions entry point.
 *
 * Phase 3: catalog callables (search, ISBN lookup, work/author/series details,
 * trending). Phase 8: deleteAccount. 2026-12-04: admin catalog tools.
 * 2026-12-05: Chapter's own catalogue (admin only). 2026-12-07: an admin can
 * use it in their own app.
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
  catalogShelf,
  catalogSimilar,
  catalogTrending,
} from "./catalog/callables";
export { deleteAccount, sweepDeletedAccounts } from "./account/deleteAccount";
export {
  adminCatalogSource,
  adminListReports,
  adminMergeWorks,
  adminResolveReport,
  adminStats,
  adminUpsertWork,
  reportCatalogIssue,
} from "./admin/callables";
export {
  chapterDelete,
  chapterFind,
  chapterGet,
  chapterRemoveEdition,
  chapterSaveEdition,
  chapterUpsertAuthor,
  chapterUpsertBook,
  chapterUpsertSeries,
} from "./chapterCatalog/callables";
export {
  spotifyBeginLink,
  spotifyDisconnect,
  spotifyListPlaylists,
  spotifyNowPlaying,
  spotifyOAuthCallback,
  spotifyPause,
  spotifyPlay,
  spotifySeek,
  spotifySkip,
  spotifyStatus,
} from "./spotify/callables";
