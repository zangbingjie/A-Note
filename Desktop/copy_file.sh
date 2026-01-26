#!/bin/bash

set -e  # 遇到任何错误立即退出

# 检查是否传入了两个参数
if [ $# -lt 2 ]; then
  echo "Usage: $0 <source-repo-id> <target-repo-id> [username:password]"
  echo "示例: $0 6rkavnws 1o6h2x0r user:pass"
  exit 1
fi

SOURCE_ID="$1"
TARGET_ID="$2"
AUTH="$3"

# 配置源仓库和目标仓库的 URL
SOURCE_ZIP="https://gitea-1-24-6.onrender.com/pfp-online/moxt-project-${SOURCE_ID}/archive/main.zip"
TARGET_REPO="https://gitea-testing.onrender.com/pfp-2/moxt-project-${TARGET_ID}.git"

# 配置目标仓库的分支
TARGET_BRANCH="main"

# 临时目录来存放克隆的仓库
TEMP_DIR=$(mktemp -d)
echo "临时目录: $TEMP_DIR"

# 确保脚本退出时清理临时目录
cleanup() {
  echo "清理临时目录..."
  rm -rf "$TEMP_DIR"
}
trap cleanup EXIT

# 构建 curl 命令
CURL_OPTS="-L -o $TEMP_DIR/source.zip"
if [ -n "$AUTH" ]; then
  CURL_OPTS="$CURL_OPTS -u $AUTH"
  echo "使用认证信息下载..."
fi

# 下载源仓库的 zip 文件
echo "下载源仓库: $SOURCE_ZIP"
HTTP_CODE=$(curl $CURL_OPTS -w "%{http_code}" "$SOURCE_ZIP")

echo "HTTP 状态码: $HTTP_CODE"

# 检查文件类型
FILE_TYPE=$(file "$TEMP_DIR/source.zip")
echo "文件类型: $FILE_TYPE"

# 如果是 HTML 而不是 zip，显示内容并退出
if [[ "$FILE_TYPE" == *"HTML"* ]] || [[ "$FILE_TYPE" == *"text"* ]]; then
  echo ""
  echo "========== 错误: 服务器返回了 HTML 而不是 zip =========="
  echo "这通常意味着需要认证或者仓库不存在"
  echo ""
  echo "服务器返回内容:"
  echo "----------------------------------------------"
  cat "$TEMP_DIR/source.zip"
  echo ""
  echo "----------------------------------------------"
  echo ""
  echo "请尝试添加认证信息:"
  echo "  sh copy_file.sh $SOURCE_ID $TARGET_ID username:password"
  exit 1
fi

# 解压 zip 文件
echo "解压文件..."
unzip -q "$TEMP_DIR/source.zip" -d "$TEMP_DIR"

# 找到解压后的目录（通常是 moxt-project-xxx-main 或 moxt-project-xxx）
SOURCE_DIR=$(find "$TEMP_DIR" -maxdepth 1 -type d -name "moxt-project-*" | head -1)
if [ -z "$SOURCE_DIR" ]; then
  echo "错误: 找不到解压后的目录"
  echo "临时目录内容:"
  ls -la "$TEMP_DIR"
  exit 1
fi

echo "源目录: $SOURCE_DIR"
cd "$SOURCE_DIR"

# 初始化 git 仓库
echo "初始化 git 仓库..."
git init
git remote add target "$TARGET_REPO"

# 添加所有文件并提交
echo "提交更改..."
git add .
git commit -m "Copied files from source-repo"

# 强制推送到目标仓库
echo "推送到目标仓库..."
git config --global http.postBuffer 524288000
git push target HEAD:"$TARGET_BRANCH" --force

echo "操作完成！"
