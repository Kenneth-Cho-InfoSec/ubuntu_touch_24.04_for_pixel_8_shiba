#!/bin/bash
# VM setup for the shiba Ubuntu Touch build (32 vCPU / 128 GB VM).
# Reconstructed from the original session script (lost with /tmp).
# OOM avoidance: 32 GB swapfile with swappiness=10 as burst overflow,
# and builds are capped at -j28 instead of all 32 cores.
set -x

echo "=== OOM protections: 32GB swapfile, swappiness=10 ==="
if [ ! -f /swapfile ]; then
  sudo fallocate -l 32G /swapfile && sudo chmod 600 /swapfile && sudo mkswap /swapfile && sudo swapon /swapfile
fi
grep -q swapfile /etc/fstab || echo '/swapfile none swap sw 0 0' | sudo tee -a /etc/fstab
echo 'vm.swappiness=10' | sudo tee /etc/sysctl.d/99-build.conf
sudo sysctl -w vm.swappiness=10

echo "=== apt deps ==="
export DEBIAN_FRONTEND=noninteractive
sudo apt-get update -qq
PKGS="bc bison build-essential ccache curl wget git git-lfs gnupg gperf imagemagick kmod protobuf-compiler python3-protobuf lib32readline-dev lib32z1-dev libdw-dev libelf-dev libgnutls28-dev lz4 zstd libsdl1.2-dev libssl-dev libxml2 libxml2-utils lzop pngcrush rsync schedtool squashfs-tools xsltproc xxd zip unzip zlib1g-dev python3 python3-pip aria2 flex cpio android-sdk-libsparse-utils gcc-aarch64-linux-gnu"
FAIL=""
for p in $PKGS; do sudo apt-get install -y -qq --no-install-recommends $p >/dev/null 2>&1 || FAIL="$FAIL $p"; done
echo "APT_FAILED_PKGS:$FAIL"

mkdir -p ~/bin
curl -s https://storage.googleapis.com/git-repo-downloads/repo > ~/bin/repo && chmod a+x ~/bin/repo
export PATH=$HOME/bin:$PATH
git config --global user.email "builder@localhost"
git config --global user.name "Builder"
git lfs install
# Forgejo SSH repos from git.deusch.me need the host key (or use https remotes)
mkdir -p ~/.ssh && ssh-keyscan -p 222 git.deusch.me >> ~/.ssh/known_hosts 2>/dev/null || true
echo UT_SETUP_DONE
