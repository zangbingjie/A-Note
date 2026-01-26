#!/bin/bash

# 检查是否传入了两个参数
if [ $# -ne 2 ]; then
  echo "Usage: $0 <source-repo-url> <target-repo-url>"
  exit 1
fi
# 配置源仓库和目标仓库的 URL
SOURCE_REPO=`https://gitea-1-24-6.onrender.com/pfp-online/moxt-project-{$1}`
TARGET_REPO=`https://gitea-testing.onrender.com/pfp-2/moxt-project-{$2}`

# 配置目标仓库的分支
TARGET_BRANCH="main"

# 临时目录来存放克隆的仓库
TEMP_DIR=$(mktemp -d)

# 克隆源仓库
echo "克隆源仓库..."
git clone $SOURCE_REPO $TEMP_DIR/source-repo
cd $TEMP_DIR/source-repo

# 添加目标仓库为远程
echo "添加目标仓库..."
git remote add $TARGET_REPO

# 获取目标仓库的最新数据
echo "获取目标仓库的数据..."
git fetch

# 切换到目标分支
echo "切换到目标分支 $TARGET_BRANCH..."
git checkout -b $TARGET_BRANCH origin/$TARGET_BRANCH

# 选择是否清空目标仓库文件，或遇到冲突时覆盖
echo "清空目标仓库文件..."
git rm -rf .

# 拷贝源仓库文件到目标仓库
echo "拷贝文件到目标仓库..."
cp -r $TEMP_DIR/source-repo/* .

# 提交更改
echo "提交更改..."
git add .
git commit -m "Copied files from source-repo (overwriting old files)"

# 强制推送到目标仓库，覆盖现有文件
echo "推送到目标仓库..."
git config --global http.postBuffer 524288000
git push origin $TARGET_BRANCH --force

# 清理临时目录
echo "清理临时目录..."
rm -rf $TEMP_DIR

echo "操作完成！"
