#! /usr/bin/env bash

set -o errexit
set -o pipefail
set -x

OSXCROSS_COMMIT=e713090b7f4d012a332217a4e8298aec03eacfe2
mkdir -p /opt/osxcross
curl -fsSL https://github.com/tpoechtrager/osxcross/archive/${OSXCROSS_COMMIT}.tar.gz | tar -xz --strip-components=1 -C /opt/osxcross

set +x
cd /opt/osxcross/tarballs
set -x
curl -L -o MacOSX11.1.sdk.tar.xz https://github.com/larskanis/MacOSX-SDKs/releases/download/11.1/MacOSX11.1.sdk.tar.xz
tar -xf MacOSX11.1.sdk.tar.xz -C .
cp -rf /usr/lib/llvm-16/include/c++ MacOSX11.1.sdk/usr/include/c++
cp -rf /usr/include/*-linux-gnu/c++/*/bits/ MacOSX11.1.sdk/usr/include/c++/v1/bits
tar -cJf MacOSX11.1.sdk.tar.xz MacOSX11.1.sdk
rm -rf MacOSX11.1.sdk

set +x
cd /opt/osxcross
set -x
UNATTENDED=1 SDK_VERSION=11.1 OSX_VERSION_MIN=10.13 USE_CLANG_AS=1 ./build.sh
ln -s /usr/bin/llvm-config-16 /usr/bin/llvm-config
ENABLE_COMPILER_RT_INSTALL=1 SDK_VERSION=11.1 ./build_compiler_rt.sh
rm -rf *~ build tarballs/*

echo "export PATH=/opt/osxcross/target/bin:\$PATH" >> /etc/rubybashrc
echo "export MACOSX_DEPLOYMENT_TARGET=10.13" >> /etc/rubybashrc
echo "export OSXCROSS_MP_INC=1" >> /etc/rubybashrc
echo "export OSXCROSS_PKG_CONFIG_USE_NATIVE_VARIABLES=1" >> /etc/rubybashrc


# Add links to build tools without target version kind of:
#   arm64-apple-darwin-clang   =>   arm64-apple-darwin20.1-clang
rm -f /opt/osxcross/target/bin/*-apple-darwin-*
find /opt/osxcross/target/bin/ -name '*-apple-darwin[0-9]*' | sort | while read f ; do d=`echo $f | sed s/darwin[0-9\.]*/darwin/`; printf '#!/bin/sh\nexec %s "$@"\n' "$f" | tee $d && chmod +x $d ; done

# There's no objdump in osxcross but we can use llvm's
ln -s /usr/lib/llvm-16/bin/llvm-objdump /opt/osxcross/target/bin/x86_64-apple-darwin-objdump
ln -s /usr/lib/llvm-16/bin/llvm-objdump /opt/osxcross/target/bin/aarch64-apple-darwin-objdump

# install /usr/bin/codesign and make a symlink for codesign_allocate (the architecture doesn't matter)
git clone -q https://github.com/nix-community/sigtool
cd sigtool
git checkout db019411a2770436d677533a097f63285831ca75
make install
ln -s /opt/osxcross/target/bin/x86_64-apple-darwin[0-9]*-codesign_allocate /usr/bin/codesign_allocate
