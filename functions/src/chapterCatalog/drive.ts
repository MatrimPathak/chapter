/**
 * Google Drive file ids, as found in a share link
 * (https://drive.google.com/file/d/<id>/view). Prologue, the audiobook
 * player, streams an audio edition's files from them.
 */

/** A Drive file id: letters, digits, `-` and `_`; 25 to 100 long. */
export const DRIVE_FILE_ID = /^[A-Za-z0-9_-]{25,100}$/;

/** At most this many files per edition (a book split into parts). */
export const MAX_DRIVE_FILES = 300;
