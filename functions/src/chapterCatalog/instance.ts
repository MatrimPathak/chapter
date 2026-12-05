import { getFirestore } from "firebase-admin/firestore";

import { FirestoreChapterStore } from "./firestoreStore";
import { ChapterCatalogService } from "./service";

let service: ChapterCatalogService | undefined;

/** Chapter's own catalogue, for its callables and `adminStats`' count. */
export function chapterCatalog(): ChapterCatalogService {
  service ??= new ChapterCatalogService(
    new FirestoreChapterStore(getFirestore()),
  );
  return service;
}
