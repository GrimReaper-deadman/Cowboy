#!/bin/bash
set -e

# Config
PROJECT_DIR="/data/data/com.termux/files/home/CowboyApp"
SDK_JAR="/data/data/com.termux/files/home/android.jar"
BUILD_DIR="$PROJECT_DIR/build"
SRC_DIR="$PROJECT_DIR/app/src/main"
RES_DIR="$SRC_DIR/res"
MANIFEST="$SRC_DIR/AndroidManifest.xml"
PACKAGE="com.cowboy.buddy"
KEYSTORE="$PROJECT_DIR/debug.keystore"
KEY_ALIAS="androiddebugkey"
KEY_PASS="android"

# Clean
rm -rf "$BUILD_DIR"
mkdir -p "$BUILD_DIR/obj" "$BUILD_DIR/dex"

echo "1. Compiling resources..."
aapt2 compile --dir "$RES_DIR" -o "$BUILD_DIR/res.zip"

echo "2. Linking resources and generating R.java..."
# We need to make sure the output directory for R.java exists
mkdir -p "$BUILD_DIR/gen"
aapt2 link --manifest "$MANIFEST" -I "$SDK_JAR" \
    --java "$BUILD_DIR/gen" \
    -o "$BUILD_DIR/app-unsigned.apk" \
    "$BUILD_DIR/res.zip"

echo "3. Compiling Java sources..."
# Find all Java files in src/main/java and the generated gen directory
JAVA_FILES=$(find "$SRC_DIR/java" "$BUILD_DIR/gen" -name "*.java")
javac -source 1.8 -target 1.8 -d "$BUILD_DIR/obj" -classpath "$SDK_JAR" $JAVA_FILES

echo "4. Dexing classes..."
# Find all .class files
CLASS_FILES=$(find "$BUILD_DIR/obj" -name "*.class")
d8 --output "$BUILD_DIR/dex" $CLASS_FILES --lib "$SDK_JAR"

echo "5. Adding classes.dex to APK..."
cp "$BUILD_DIR/app-unsigned.apk" "$BUILD_DIR/app-with-dex.apk"
cd "$BUILD_DIR/dex"
zip -u "$BUILD_DIR/app-with-dex.apk" classes.dex
cd "$PROJECT_DIR"

echo "6. Zipaligning APK..."
zipalign -f 4 "$BUILD_DIR/app-with-dex.apk" "$BUILD_DIR/app-aligned.apk"

echo "7. Signing APK..."
apksigner sign --ks "$KEYSTORE" --ks-pass "pass:$KEY_PASS" --ks-key-alias "$KEY_ALIAS" \
    --out "$PROJECT_DIR/CowboyBuddy_S25.apk" "$BUILD_DIR/app-aligned.apk"

echo "Build complete! APK at $PROJECT_DIR/CowboyBuddy_S25.apk"
ls -l "$PROJECT_DIR/CowboyBuddy_S25.apk"
