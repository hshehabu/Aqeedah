# A test build that takes its audio from this laptop (see serve.py). Not for sharing: the
# release APK in Music/Aqeedah/apk is built without this.
export JAVA_HOME='D:\Java\jdk-17'
cd /c/Users/Admin/hamza/Aqeedah/app || exit 1
env 'ORG_GRADLE_PROJECT_kotlin.compiler.execution.strategy=in-process' flutter build apk --release \
  --target-platform android-arm64 --dart-define=AUDIO_BASE_URL=http://127.0.0.1:8766/ > build/apk.log 2>&1
r=$?; echo "build $r"; tail -1 build/apk.log
[ $r = 0 ] && /d/Android/platform-tools/adb.exe install -r build/app/outputs/flutter-apk/app-release.apk | tail -1
/d/Android/platform-tools/adb.exe reverse tcp:8766 tcp:8766
