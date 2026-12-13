#!/bin/zsh
# Baut libimobiledevice samt Abhängigkeiten als Universal-Programme (arm64 + x86_64) und legt die
# benötigten Programme und Bibliotheken nach MorpheusBattery/libimobiledevice.
#
# Aufruf (im Projektordner):  Tools/build-libimobiledevice.sh
#                             Tools/build-libimobiledevice.sh --stage-only   nur zusammenstellen (nach einem Bau)
# Braucht: Xcode, pkg-config (brew install pkgconf). Autotools sind nicht nötig, die Release-Archive
# bringen ihr configure mit.
#
# Die Programme finden ihre Bibliotheken über @executable_path/../lib, wie bisher.
# release.sh signiert alles danach mit der Developer ID; hier wird nur ad hoc signiert.

set -euo pipefail

ROOT=${0:A:h:h}
WORK=$ROOT/build/libimobiledevice
DL=$WORK/dl
DEST=$ROOT/MorpheusBattery/libimobiledevice
TOOLS=$ROOT/Tools/libimobiledevice-tools
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
export MACOSX_DEPLOYMENT_TARGET=15.0
JOBS=$(sysctl -n hw.ncpu)

# Name, Version, Adresse, SHA-256 (geprüft gegen die Angaben der Projekte)
PACKAGES=(
  "openssl 3.5.10 https://github.com/openssl/openssl/releases/download/openssl-3.5.10/openssl-3.5.10.tar.gz 809c73022dfbda5dc7c6c6908cb838d59cbbace61c02f4e6b5cbf0b3c456ca03"
  "libplist 2.8.1 https://github.com/libimobiledevice/libplist/releases/download/2.8.1/libplist-2.8.1.tar.bz2 2a1792e5820e1657c173735fde75baeebd6dd967d2ac47be1e3891ddc64ebefa"
  "libimobiledevice-glue 1.3.3 https://github.com/libimobiledevice/libimobiledevice-glue/releases/download/1.3.3/libimobiledevice-glue-1.3.3.tar.bz2 920ce01382a32695f49b23292b4979a03f0afd16c58e8755d8b7f41804acc1a9"
  "libusbmuxd 2.1.1 https://github.com/libimobiledevice/libusbmuxd/releases/download/2.1.1/libusbmuxd-2.1.1.tar.bz2 5546f1aba1c3d1812c2b47d976312d00547d1044b84b6a461323c621f396efce"
  "libtatsu 1.1.1 https://github.com/libimobiledevice/libtatsu/releases/download/1.1.1/libtatsu-1.1.1.tar.bz2 18f471f131c1d55ccc02fa09565d870030c6ce92f737b89fe1b3849941ebb303"
  "libimobiledevice 1.4.0 https://github.com/libimobiledevice/libimobiledevice/releases/download/1.4.0/libimobiledevice-1.4.0.tar.bz2 23cc0077e221c7d991bd0eb02150a0d49199bcca1ddf059edccee9ffd914939d"
)
# Programme, die MorpheusBattery aufruft
PROGRAMS=(idevice_id ideviceinfo idevicesyslog idevicediagnostics)

step() { print -P "\n%B▸ $1%b" }

step "Quellen laden und prüfen"
mkdir -p $DL
for p in $PACKAGES; do
  a=(${=p}); url=${a[3]}; sum=${a[4]}; file=$DL/${url:t}
  [[ -f $file ]] || curl -sSfL -o $file $url
  [[ $(shasum -a 256 $file | cut -d' ' -f1) == $sum ]] || { echo "Prüfsumme falsch: ${file:t}"; exit 1; }
done
echo "✓ ${#PACKAGES} Archive, Prüfsummen stimmen"

STAGE_ONLY=0
[[ ${1:-} == --stage-only ]] && STAGE_ONLY=1
for arch in arm64 x86_64; do
  (( STAGE_ONLY )) && break
  PREFIX=$WORK/out/$arch
  BUILD=$WORK/build-$arch
  rm -rf $PREFIX $BUILD; mkdir -p $PREFIX $BUILD
  host=$([[ $arch == arm64 ]] && echo aarch64-apple-darwin || echo x86_64-apple-darwin)
  export CC="clang -arch $arch" CXX="clang++ -arch $arch"
  export CFLAGS="-O2 -mmacosx-version-min=$MACOSX_DEPLOYMENT_TARGET" CXXFLAGS="-O2 -mmacosx-version-min=$MACOSX_DEPLOYMENT_TARGET"
  export LDFLAGS="-mmacosx-version-min=$MACOSX_DEPLOYMENT_TARGET -Wl,-headerpad_max_install_names"
  # Nur die eigenen Bibliotheken finden, nie die von Homebrew
  export PKG_CONFIG_LIBDIR=$PREFIX/lib/pkgconfig PKG_CONFIG_PATH=$PREFIX/lib/pkgconfig

  for p in $PACKAGES; do
    a=(${=p}); name=${a[1]}; version=${a[2]}; file=$DL/${a[3]:t}
    step "$name $version ($arch)"
    tar -xf $file -C $BUILD
    cd $BUILD/$name-$version
    case $name in
      openssl)
        ./Configure darwin64-$arch-cc --prefix=$PREFIX --libdir=lib shared no-tests no-docs no-apps no-module \
          -mmacosx-version-min=$MACOSX_DEPLOYMENT_TARGET > /dev/null
        make -j$JOBS > /dev/null
        make install_sw > /dev/null ;;
      libtatsu)
        # libcurl gehört zu macOS, hat aber keine .pc-Datei
        libcurl_CFLAGS="-isysroot $(xcrun --show-sdk-path)" libcurl_LIBS="-lcurl" ./configure --host=$host --prefix=$PREFIX --disable-static > /dev/null
        make -j$JOBS > /dev/null && make install > /dev/null ;;
      libplist)
        ./configure --host=$host --prefix=$PREFIX --disable-static --without-cython --without-tools > /dev/null
        make -j$JOBS > /dev/null && make install > /dev/null ;;
      libimobiledevice)
        ./configure --host=$host --prefix=$PREFIX --disable-static --without-cython > /dev/null
        make -j$JOBS > /dev/null && make install > /dev/null ;;
      *)
        ./configure --host=$host --prefix=$PREFIX --disable-static > /dev/null
        make -j$JOBS > /dev/null && make install > /dev/null ;;
    esac
  done

done

# Eigene Hilfsprogramme (auch bei --stage-only neu, damit Änderungen an Tools/libimobiledevice-tools greifen)
for arch in arm64 x86_64; do
  PREFIX=$WORK/out/$arch
  step "Eigene Hilfsprogramme ($arch)"
  for tool in wificonnection comptest; do
    clang -arch $arch -O2 -Wall -mmacosx-version-min=$MACOSX_DEPLOYMENT_TARGET \
      -DPACKAGE_VERSION="\"$(PKG_CONFIG_LIBDIR=$PREFIX/lib/pkgconfig pkg-config --modversion libimobiledevice-1.0)\"" \
      -I$PREFIX/include $TOOLS/$tool.c -L$PREFIX/lib -limobiledevice-1.0 -lplist-2.0 \
      -mmacosx-version-min=$MACOSX_DEPLOYMENT_TARGET -Wl,-headerpad_max_install_names -o $PREFIX/bin/$tool
  done
done

step "Universal-Dateien zusammenstellen"
STAGE=$WORK/stage
rm -rf $STAGE; mkdir -p $STAGE/bin $STAGE/lib
ARM=$WORK/out/arm64 X86=$WORK/out/x86_64
# Benötigte Bibliotheken: alles, was die Programme (rekursiv) aus dem eigenen Präfix laden
typeset -aU libs
queue=($ARM/bin/${^PROGRAMS} $ARM/bin/wificonnection $ARM/bin/comptest)
while (( ${#queue} )); do
  f=${queue[1]}; shift queue
  for dep in $(otool -L $f | awk 'NR>1 {print $1}' | grep "^$ARM/lib/"); do
    real=${dep:t}
    if (( ! ${libs[(Ie)$real]} )); then libs+=$real; queue+=$ARM/lib/$real; fi
  done
done
for lib in $libs; do lipo -create $ARM/lib/$lib $X86/lib/$lib -output $STAGE/lib/$lib; done
for prog in $PROGRAMS wificonnection comptest; do lipo -create $ARM/bin/$prog $X86/bin/$prog -output $STAGE/bin/$prog; done

step "Bibliothekspfade auf @executable_path/../lib umstellen"
for f in $STAGE/lib/* $STAGE/bin/*; do
  [[ $f == */lib/* ]] && install_name_tool -id @executable_path/../lib/${f:t} $f 2>/dev/null
  for dep in $(otool -L $f | awk 'NR>1 {print $1}' | grep -E "^($ARM|$X86)/lib/"); do
    install_name_tool -change $dep @executable_path/../lib/${dep:t} $f 2>/dev/null
  done
done
# Keine Verweise mehr auf die Bauordner?
if otool -L $STAGE/lib/* $STAGE/bin/* | grep -E "^[[:space:]]+$WORK"; then echo "Absolute Pfade übrig"; exit 1; fi
for f in $STAGE/lib/* $STAGE/bin/*; do codesign -f -s - $f 2>/dev/null; done

step "Nach MorpheusBattery/libimobiledevice übernehmen"
rm -rf $DEST/bin $DEST/lib $DEST/licenses
cp -R $STAGE/bin $STAGE/lib $DEST/
# Lizenztexte liegen bei (LGPL für libimobiledevice & Co., Apache 2.0 für OpenSSL)
mkdir -p $DEST/licenses
for p in $PACKAGES; do
  a=(${=p}); dir=$WORK/build-arm64/${a[1]}-${a[2]}
  for f in $dir/COPYING $dir/COPYING.LESSER $dir/LICENSE $dir/LICENSE.txt; do
    [[ -f $f ]] && cp $f $DEST/licenses/${a[1]}-${f:t}
  done
done
ls -l $DEST/bin $DEST/lib
$DEST/bin/ideviceinfo --version
