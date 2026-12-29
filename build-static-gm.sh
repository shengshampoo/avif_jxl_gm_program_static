#! /bin/bash

set -e

WORKSPACE=/tmp/workspace


# libde265
cd $WORKSPACE
git clone https://github.com/strukturag/libde265.git
cd libde265
mkdir build0
cd build0
cmake -G Ninja -DCMAKE_INSTALL_PREFIX=/usr -DENABLE_ENCODER=ON -DENABLE_ENCODER=OFF -DCMAKE_BUILD_TYPE=MinSizeRel -DBUILD_SHARED_LIBS=OFF -DCMAKE_EXE_LINKER_FLAGS="-static --static -no-pie -s" ..
sed -i 's@libSDL2-2.0.so.0.3200.10@libSDL2.a@g' ./build.ninja
ninja
ninja install


# libheif
cd $WORKSPACE
git clone https://github.com/strukturag/libheif.git
cd libheif
mkdir build0
cd build0
cmake -G Ninja -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=MinSizeRel -DBUILD_SHARED_LIBS=OFF -DCMAKE_EXE_LINKER_FLAGS="-static --static -no-pie -s" \
 -DZLIB_LIBRARY_RELEASE=/usr/lib/libz.a -DLIBSHARPYUV_LIBRARY=/usr/lib/libsharpyuv.a -DPNG_LIBRARY_RELEASE=/usr/lib/libpng.a \
 -DWITH_AOM_DECODER=true -DWITH_AOM_ENCODER=true -DWITH_SvtEnc=true -DWITH_DAV1D=true \
 -DWITH_OpenJPEG_DECODER=true -DWITH_OpenJPEG_ENCODER=true -DWITH_OPENJPH_ENCODER=true -DCMAKE_CXX_FLAGS="-fpermissive" ..
sed -i 's@libtiff.so@libtiff.a@g'  ./build.ninja
sed -i 's@libtiff.a@libtiff.a /usr/lib/libzstd.a /usr/lib/libdeflate.a /usr/lib/libz.a /usr/lib/libwebp.a /usr/lib/libjpeg.a /usr/lib/libpng.a /usr/lib/liblzma.a /usr/lib/libsharpyuv.a@g' ./build.ninja
sed -i 's@libSDL2-2.0.so.0.3200.10@libSDL2.a@g' ./build.ninja
sed -i 's@libwebpmux.so@libwebpmux.a@g' ./build.ninja
sed -i 's@libwebp.so@libwebp.a@g' ./build.ninja
sed -i 's@libjpeg.so@libjpeg.a@g' ./build.ninja
ninja
ninja install

# brotli
cd $WORKSPACE
git clone https://github.com/google/brotli.git
cd brotli
mkdir build
cd build
cmake -G Ninja -DCMAKE_INSTALL_PREFIX=/usr -DCMAKE_BUILD_TYPE=MinSizeRel -DBUILD_SHARED_LIBS=OFF ..
ninja
ninja install

# gperftools
cd $WORKSPACE
git clone https://github.com/gperftools/gperftools.git
cd gperftools
./autogen.sh
LDFLAGS="-static --static -no-pie -s" ./configure --prefix=/usr
make
make install

# JBIG-KIT
cd $WORKSPACE
curl -s https://www.cl.cam.ac.uk/~mgk25/jbigkit/download/jbigkit-2.2.tar.gz | tar x --gzip
cd jbigkit-2.2
make
cp libjbig/*.h /usr/include/
cp libjbig/*.a /usr/lib/
cp pbmtools/jbgtopbm pbmtools/pbmtojbg /usr/bin/

# graphicsmagick
cd $WORKSPACE
curl -SL http://downloads.sourceforge.net/project/graphicsmagick/graphicsmagick/1.3.50/GraphicsMagick-1.3.50.tar.xz | tar x --xz
cd GraphicsMagick-1.3.50
# Modify only the 2nd "failed -gt 0" encountered after "checking if TIFF package is complete"
sed -i '/checking if TIFF package is complete/,/failed -gt 0/ {
  /failed -gt 0/!b
  n
  /failed -gt 0/ s/failed -gt 0/failed -gt 20/
}' configure

# Modify only the first "failed" before "LIB_TCMALLOC=-ltcmalloc_minimal" from "-gt 0" to "-ge 0"
tac configure | sed -E '/LIB_TCMALLOC=-ltcmalloc/,/test \$passed -gt 0/ {
  /test \$passed -gt 0/ s/-gt 0/-ge 0/
  :a; n; ba
}' | tac > configure.tmp && mv configure.tmp configure

sed -i 's/have_tcmalloc=no/have_tcmalloc=yes/g; s/LIB_TCMALLOC=""/LIB_TCMALLOC="-ltcmalloc_minimal"/g' configure

# Modify only the 2nd "failed -gt 0" encountered after "checking if HEIF package is complete"
sed -i '/checking if HEIF package is complete/,/failed -gt 0/ {
  /failed -gt 0/!b
  n
  /failed -gt 0/ s/failed -gt 0/failed -gt 20/
}' configure
chmod +x configure
LDFLAGS="-static -static-libgcc -no-pie -s" \
LIBS="-lde265 -lheif -lbrotlienc -lbrotlidec -lbrotlicommon -lavif -laom -lgav1 -ldav1d -lSvtAv1Enc -lrav1e -lyuv -ldeflate -lstdc++ -lz" \
./configure \
  --prefix=/usr/local/graphicsmagickmm \
  --without-x \
  --with-tcmalloc \
  --with-lcms2=yes \
  --with-jbig=yes
make
make install

cd /usr/local
tar vcJf ./graphicsmagickmm.tar.xz graphicsmagickmm
mv ./graphicsmagickmm.tar.xz /work/artifact/
