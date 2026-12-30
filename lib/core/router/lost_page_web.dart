import 'dart:js_interop';

@JS('window.location.replace')
external void _replaceLocation(String url);

@JS('document.baseURI')
external String get _baseUri;

/// Leaves the app for the "25th hour" page in `web/lost/`. It replaces the bad
/// address, so the browser's Back button doesn't return to it.
bool openLostPage() {
  _replaceLocation(Uri.parse(_baseUri).resolve('lost/').toString());
  return true;
}
