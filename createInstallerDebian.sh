#!/bin/sh
# Optional arg: path to the distro-specific squirrel build dir (default: bin/squirrel)
SRCBINDIR=${1:-bin/squirrel}

PACKAGE=squirrel_2026.11.541
LIBDIR=$PACKAGE/lib/x86_64-linux-gnu/
BINDIR=$PACKAGE/usr/local/bin/
DEBDIR=$PACKAGE/DEBIAN

# squirrel can't open packages without the 7-Zip library it loads at runtime,
# so refuse to build a .deb without it
if [ ! -f "$SRCBINDIR/7z.so" ]; then
    echo "ERROR: $SRCBINDIR/7z.so not found. Rebuild squirrel (the CMake build produces it) before packaging"
    exit 1
fi

mkdir -p $LIBDIR
mkdir -p $BINDIR
mkdir -p $DEBDIR

# try to copy the binaries to their final locations (this may fail because it requires sudo, but its not a critical step to build)
cp -uv $SRCBINDIR/libsquirrel* $LIBDIR
cp -uv bin/gdcm/bin/libgdcm* $LIBDIR
cp -uv ~/Qt/6.9.3/gcc_64/lib/libQt6Sql.so* ~/Qt/6.9.3/gcc_64/lib/libQt6Network.so* ~/Qt/6.9.3/gcc_64/lib/libQt6Core.so* $LIBDIR
cp -uv ~/Qt/6.9.3/gcc_64/lib/libicui18n.so.73 ~/Qt/6.9.3/gcc_64/lib/libicuuc.so.73 ~/Qt/6.9.3/gcc_64/lib/libicudata.so.73 $LIBDIR

cp -uv $SRCBINDIR/squirrel $BINDIR
cp -uv $SRCBINDIR/7z.so $SRCBINDIR/7zip-*.txt $BINDIR   # 7-Zip library squirrel loads (next to the binary)

echo "Package: squirrel
Version: 2026.11.541
Section: base
Priority: optional
Architecture: amd64
Maintainer: Greg Book <gregory.a.book@gmail.com>
Description: Squirrel utilities" > $DEBDIR/control

dpkg-deb --build $PACKAGE