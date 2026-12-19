/// The build label the app shows in «حول التطبيق».
///
/// It is written by hand next to the pubspec version, because the point of it
/// is that he can tell two APKs apart on his phone without a debug tool. Bump
/// both together: pubspec `version: X.Y.Z+N` and this label.
const String kAppVersion = '1.1.0';
const String kAppBuild = '2';
const String kAppBuildLabel = 'الإصدار $kAppVersion (بناء $kAppBuild)';
