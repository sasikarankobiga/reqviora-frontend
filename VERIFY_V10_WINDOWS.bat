@echo off
setlocal
cd /d "%~dp0"
call flutter pub get
if errorlevel 1 goto fail
call dart format --output=none lib/features/studio_v7 test/studio_v10_locked_changes_test.dart
if errorlevel 1 goto fail
call flutter analyze
if errorlevel 1 goto fail
call flutter test test/studio_v10_locked_changes_test.dart test/studio_v8_spec_corrections_test.dart test/studio_v7_spec_test.dart test/studio_v8_quality_test.dart test/frontend_v9
if errorlevel 1 goto fail
call flutter test
if errorlevel 1 goto fail
call flutter build web --release
if errorlevel 1 goto fail
echo All verification gates completed.
exit /b 0
:fail
echo Verification failed. Copy the first error.
exit /b 1
