#!/usr/bin/env bash
# Compila para Switch 2 las bibliotecas que necesita el núcleo ARMSX2 (estáticas, mismas versiones que
# fija ARMSX2 en su CI). Sin SDL, sin cubeb, sin curl ni pcap.
#
#   deps/build-deps.sh <prefijo> <árbol de ARMSX2>
#
# Necesita DEVKITPRO y PS2K2_CPU_FLAGS (los prepara setup.sh) y cmake + ninja + python3 en el host.
set -euo pipefail

PREFIX="$(realpath -m "$1")"
ARMSX2="$(realpath "$2")"
HERE="$(cd "$(dirname "$0")" && pwd)"
TOOLCHAIN="$HERE/../cmake/switch2-toolchain.cmake"
export PS2K2_DEPS_PREFIX="$PREFIX"
JOBS="${JOBS:-$(nproc)}"

ZLIB=1.3.1
LIBPNG=1.6.51
JPEGTURBO=3.2.0
ZSTD=1.5.7
LZ4=1.10.0
LIBWEBP=1.6.0
FREETYPE=2.14.1
PLUTOVG=1.3.2
PLUTOSVG=0.0.7
SHADERC=2025.4
SHADERC_GLSLANG=7a47e2531cb334982b2a2dd8513dca0a3de4373d
SHADERC_SPIRVHEADERS=b824a462d4256d720bebb40e78b9eb8f78bbb305
SHADERC_SPIRVTOOLS=971a7b6e8d7740035bbff089bbbf9f42951ecfd5

mkdir -p "$PREFIX" "$PREFIX/src"
cd "$PREFIX/src"

fetch() { # url fichero
	[ -s "$2" ] && return 0
	for try in 1 2 3; do
		curl -fsSL --retry 3 -o "$2.part" "$1" && mv "$2.part" "$2" && return 0
		echo "reintento $try: $1"; sleep 5
	done
	echo "No se pudo descargar $1"; exit 1
}

fetch "https://github.com/madler/zlib/releases/download/v$ZLIB/zlib-$ZLIB.tar.gz" "zlib-$ZLIB.tar.gz"
fetch "https://downloads.sourceforge.net/project/libpng/libpng16/$LIBPNG/libpng-$LIBPNG.tar.xz" "libpng-$LIBPNG.tar.xz"
fetch "https://download.sourceforge.net/libpng-apng/libpng-$LIBPNG-apng.patch.gz" "libpng-$LIBPNG-apng.patch.gz"
fetch "https://github.com/libjpeg-turbo/libjpeg-turbo/releases/download/$JPEGTURBO/libjpeg-turbo-$JPEGTURBO.tar.gz" "libjpeg-turbo-$JPEGTURBO.tar.gz"
fetch "https://github.com/facebook/zstd/releases/download/v$ZSTD/zstd-$ZSTD.tar.gz" "zstd-$ZSTD.tar.gz"
fetch "https://github.com/lz4/lz4/releases/download/v$LZ4/lz4-$LZ4.tar.gz" "lz4-$LZ4.tar.gz"
fetch "https://storage.googleapis.com/downloads.webmproject.org/releases/webp/libwebp-$LIBWEBP.tar.gz" "libwebp-$LIBWEBP.tar.gz"
fetch "https://downloads.sourceforge.net/project/freetype/freetype2/$FREETYPE/freetype-$FREETYPE.tar.xz" "freetype-$FREETYPE.tar.xz"
fetch "https://github.com/sammycage/plutovg/archive/v$PLUTOVG.tar.gz" "plutovg-$PLUTOVG.tar.gz"
fetch "https://github.com/sammycage/plutosvg/archive/v$PLUTOSVG.tar.gz" "plutosvg-$PLUTOSVG.tar.gz"
fetch "https://github.com/google/shaderc/archive/v$SHADERC.tar.gz" "shaderc-$SHADERC.tar.gz"
fetch "https://github.com/KhronosGroup/glslang/archive/$SHADERC_GLSLANG.tar.gz" "glslang-$SHADERC_GLSLANG.tar.gz"
fetch "https://github.com/KhronosGroup/SPIRV-Headers/archive/$SHADERC_SPIRVHEADERS.tar.gz" "spirv-headers-$SHADERC_SPIRVHEADERS.tar.gz"
fetch "https://github.com/KhronosGroup/SPIRV-Tools/archive/$SHADERC_SPIRVTOOLS.tar.gz" "spirv-tools-$SHADERC_SPIRVTOOLS.tar.gz"

# Mismas sumas que build-dependencies-runner.sh de ARMSX2 (zlib: la de su release oficial)
sha256sum -c --quiet <<EOF
9a93b2b7dfdac77ceba5a558a580e74667dd6fede4585b91eefb60f03b72df23  zlib-$ZLIB.tar.gz
a050a892d3b4a7bb010c3a95c7301e49656d72a64f1fc709a90b8aded192bed2  libpng-$LIBPNG.tar.xz
9c16ec5654be709f062a705d0c6f529193f1c2123fe7f102fda6733913689023  libpng-$LIBPNG-apng.patch.gz
eb33e51f49a15e023950cd7825ca74a4a2b43db8354825ac24fc1b7ee09e6fa3  zstd-$ZSTD.tar.gz
537512904744b35e232912055ccf8ec66d768639ff3abe5788d90d792ec5f48b  lz4-$LZ4.tar.gz
e4ab7009bf0629fd11982d4c2aa83964cf244cffba7347ecd39019a9e38c4564  libwebp-$LIBWEBP.tar.gz
32427e8c471ac095853212a37aef816c60b42052d4d9e48230bab3bdf2936ccc  freetype-$FREETYPE.tar.xz
7bd4e79ce18b1d47517e7e91fbb7cf19d4f01942804a519bc7c0bf32b6325dd5  plutovg-$PLUTOVG.tar.gz
78561b571ac224030cdc450ca2986b4de915c2ba7616004a6d71a379bffd15f3  plutosvg-$PLUTOSVG.tar.gz
8a89fb6612ace8954470aae004623374a8fc8b7a34a4277bee5527173b064faf  shaderc-$SHADERC.tar.gz
272d2725b140e09e85b96eecdc59c2e00c1a14cda2301767e1bf3c363a44b931  glslang-$SHADERC_GLSLANG.tar.gz
c693867f10a7760ef1bcf85419d51783586768cc2c601d03841bc6a8b2554b9c  spirv-headers-$SHADERC_SPIRVHEADERS.tar.gz
06b0a042f2e121e954badb4fd78c9e2d4bc7ed6087eceb26ab559c23cf94334f  spirv-tools-$SHADERC_SPIRVTOOLS.tar.gz
EOF

CM=(cmake -G Ninja -DCMAKE_TOOLCHAIN_FILE="$TOOLCHAIN" -DCMAKE_BUILD_TYPE=Release
    -DCMAKE_INSTALL_PREFIX="$PREFIX" -DCMAKE_PREFIX_PATH="$PREFIX" -DBUILD_SHARED_LIBS=OFF
    -DCMAKE_POSITION_INDEPENDENT_CODE=ON -Wno-dev)

build() { # dir [opciones cmake...]
	local dir="$1"; shift
	echo "=== $dir"
	"${CM[@]}" -S "$dir" -B "$dir/build-s2" "$@"
	cmake --build "$dir/build-s2" --parallel "$JOBS"
	cmake --install "$dir/build-s2"
}

done_mark() { [ -f "$PREFIX/.done-$1" ]; }
mark() { touch "$PREFIX/.done-$1"; }

if ! done_mark zlib; then
	# El CMake de zlib crea a la vez la biblioteca "compartida" y la estática, y en Switch 2 las dos se
	# llaman libz.a: se compila a mano, que son 15 ficheros.
	rm -rf "zlib-$ZLIB"; tar xf "zlib-$ZLIB.tar.gz"
	echo "=== zlib-$ZLIB"
	(
		cd "zlib-$ZLIB"
		CC="$DEVKITPRO/devkitA64/bin/aarch64-none-elf-gcc"
		for f in adler32 compress crc32 deflate gzclose gzlib gzread gzwrite inflate infback inftrees inffast trees uncompr zutil; do
			"$CC" ${PS2K2_CPU_FLAGS:-} -mtp=soft -fPIE -O2 -ffunction-sections -fdata-sections -D__SWITCH__ -DHAVE_UNISTD_H -c "$f.c" -o "$f.o"
		done
		"$DEVKITPRO/devkitA64/bin/aarch64-none-elf-ar" rcs libz.a ./*.o
		mkdir -p "$PREFIX/lib" "$PREFIX/include"
		cp libz.a "$PREFIX/lib/"
		cp zlib.h zconf.h "$PREFIX/include/"
	)
	mark zlib
fi

if ! done_mark png; then
	rm -rf "libpng-$LIBPNG"; tar xf "libpng-$LIBPNG.tar.xz"
	gzip -kdf "libpng-$LIBPNG-apng.patch.gz"
	(cd "libpng-$LIBPNG" && patch -p1 < "../libpng-$LIBPNG-apng.patch")
	build "libpng-$LIBPNG" -DPNG_TESTS=OFF -DPNG_TOOLS=OFF -DPNG_SHARED=OFF -DPNG_STATIC=ON -DPNG_FRAMEWORK=OFF
	mark png
fi

if ! done_mark jpeg; then
	rm -rf "libjpeg-turbo-$JPEGTURBO"; tar xf "libjpeg-turbo-$JPEGTURBO.tar.gz"
	build "libjpeg-turbo-$JPEGTURBO" -DENABLE_SHARED=OFF -DENABLE_STATIC=ON -DWITH_TURBOJPEG=OFF -DWITH_SIMD=OFF -DWITH_TOOLS=OFF -DWITH_TESTS=OFF
	mark jpeg
fi

if ! done_mark zstd; then
	rm -rf "zstd-$ZSTD"; tar xf "zstd-$ZSTD.tar.gz"
	echo "=== zstd"
	"${CM[@]}" -S "zstd-$ZSTD/build/cmake" -B "zstd-$ZSTD/build-s2" -DZSTD_BUILD_SHARED=OFF -DZSTD_BUILD_STATIC=ON \
		-DZSTD_BUILD_PROGRAMS=OFF -DZSTD_BUILD_TESTS=OFF -DZSTD_MULTITHREAD_SUPPORT=OFF -DZSTD_LEGACY_SUPPORT=OFF
	cmake --build "zstd-$ZSTD/build-s2" --parallel "$JOBS"; cmake --install "zstd-$ZSTD/build-s2"
	mark zstd
fi

if ! done_mark lz4; then
	rm -rf "lz4-$LZ4"; tar xf "lz4-$LZ4.tar.gz"
	echo "=== lz4"
	"${CM[@]}" -S "lz4-$LZ4/build/cmake" -B "lz4-$LZ4/build-s2" -DBUILD_STATIC_LIBS=ON -DLZ4_BUILD_CLI=OFF -DLZ4_BUILD_LEGACY_LZ4C=OFF
	cmake --build "lz4-$LZ4/build-s2" --parallel "$JOBS"; cmake --install "lz4-$LZ4/build-s2"
	mark lz4
fi

if ! done_mark webp; then
	rm -rf "libwebp-$LIBWEBP"; tar xf "libwebp-$LIBWEBP.tar.gz"
	build "libwebp-$LIBWEBP" -DWEBP_BUILD_ANIM_UTILS=OFF -DWEBP_BUILD_CWEBP=OFF -DWEBP_BUILD_DWEBP=OFF \
		-DWEBP_BUILD_GIF2WEBP=OFF -DWEBP_BUILD_IMG2WEBP=OFF -DWEBP_BUILD_VWEBP=OFF -DWEBP_BUILD_WEBPINFO=OFF \
		-DWEBP_BUILD_WEBPMUX=OFF -DWEBP_BUILD_EXTRAS=OFF -DWEBP_BUILD_FUZZTEST=OFF -DWEBP_USE_THREAD=ON
	mark webp
fi

if ! done_mark freetype; then
	rm -rf "freetype-$FREETYPE"; tar xf "freetype-$FREETYPE.tar.xz"
	build "freetype-$FREETYPE" -DFT_REQUIRE_ZLIB=ON -DFT_REQUIRE_PNG=ON -DFT_DISABLE_BZIP2=TRUE \
		-DFT_DISABLE_BROTLI=TRUE -DFT_DISABLE_HARFBUZZ=TRUE
	mark freetype
fi

if ! done_mark plutovg; then
	rm -rf "plutovg-$PLUTOVG"; tar xf "plutovg-$PLUTOVG.tar.gz"
	build "plutovg-$PLUTOVG" -DPLUTOVG_BUILD_EXAMPLES=OFF
	mark plutovg
fi

if ! done_mark plutosvg; then
	rm -rf "plutosvg-$PLUTOSVG"; tar xf "plutosvg-$PLUTOSVG.tar.gz"
	build "plutosvg-$PLUTOSVG" -DPLUTOSVG_ENABLE_FREETYPE=ON -DPLUTOSVG_BUILD_EXAMPLES=OFF
	mark plutosvg
fi

if ! done_mark shaderc; then
	rm -rf "shaderc-$SHADERC"; tar xf "shaderc-$SHADERC.tar.gz"
	(
		cd "shaderc-$SHADERC/third_party"
		tar xf "../../glslang-$SHADERC_GLSLANG.tar.gz" && mv "glslang-$SHADERC_GLSLANG" glslang
		tar xf "../../spirv-headers-$SHADERC_SPIRVHEADERS.tar.gz" && mv "SPIRV-Headers-$SHADERC_SPIRVHEADERS" spirv-headers
		tar xf "../../spirv-tools-$SHADERC_SPIRVTOOLS.tar.gz" && mv "SPIRV-Tools-$SHADERC_SPIRVTOOLS" spirv-tools
	)
	(cd "shaderc-$SHADERC" && patch -p1 < "$ARMSX2/.github/workflows/scripts/common/shaderc-changes-static.patch")
	build "shaderc-$SHADERC" -DSHADERC_SKIP_TESTS=ON -DSHADERC_SKIP_EXAMPLES=ON -DSHADERC_SKIP_COPYRIGHT_CHECK=ON \
		-DSPIRV_SKIP_EXECUTABLES=ON -DSPIRV_SKIP_TESTS=ON -DSPIRV_WERROR=OFF -DENABLE_GLSLANG_BINARIES=OFF \
		-DENABLE_CTEST=OFF -DGLSLANG_TESTS=OFF -DSHADERC_ENABLE_WERROR_COMPILE=OFF
	mark shaderc
fi

rm -rf "$PREFIX/lib/cmake/SDL3" 2>/dev/null || true
echo "Dependencias listas en $PREFIX:"
ls "$PREFIX/lib"
