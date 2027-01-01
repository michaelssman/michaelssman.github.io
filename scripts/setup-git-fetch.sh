#!/bin/sh
set -eu

cd "$(dirname "$0")/.."
if [ ! -e .git ] || ! git remote get-url origin >/dev/null; then
    echo "请在已配置 origin 的知识库克隆中运行此脚本。" >&2
    exit 1
fi

exclude='^refs/heads/gh-pages'
git config set --local --all --fixed-value --value="$exclude" remote.origin.fetch "$exclude"
git config get --local --all remote.origin.fetch
