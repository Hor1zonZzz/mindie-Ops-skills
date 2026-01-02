#!/bin/bash
# 存储路径自动探测脚本
# 用于找到最适合存放模型的大容量存储

set -e

echo "========================================"
echo "  存储路径探测"
echo "========================================"
echo ""

# 颜色定义
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# 最小推荐空间 (GB)
MIN_SPACE_GB=100

echo "1. 所有挂载点容量 (按可用空间降序排列):"
echo "----------------------------------------"
printf "%-30s %10s %10s %10s\n" "挂载点" "总容量" "已用" "可用"
echo "----------------------------------------"

df -h --output=target,size,used,avail | tail -n +2 | \
    grep -v "^/dev$\|^/sys\|^/proc\|^/run\|tmpfs\|overlay" | \
    sort -k4 -hr | \
    while read target size used avail; do
        printf "%-30s %10s %10s %10s\n" "$target" "$size" "$used" "$avail"
    done

echo ""
echo "2. 常用大存储路径检查:"
echo "----------------------------------------"

RECOMMENDED_PATH=""
MAX_AVAIL=0

for path in /data /models /home /mnt/data /mnt/models /opt /storage /disk1 /disk2; do
    if [ -d "$path" ]; then
        # 获取可用空间 (KB)
        AVAIL_KB=$(df -k "$path" 2>/dev/null | tail -1 | awk '{print $4}')
        AVAIL_GB=$((AVAIL_KB / 1024 / 1024))
        AVAIL_HUMAN=$(df -h "$path" 2>/dev/null | tail -1 | awk '{print $4}')
        
        if [ "$AVAIL_GB" -ge "$MIN_SPACE_GB" ]; then
            echo -e "${GREEN}[✓]${NC} $path: ${AVAIL_HUMAN} 可用 (推荐)"
            
            # 更新推荐路径
            if [ "$AVAIL_KB" -gt "$MAX_AVAIL" ]; then
                MAX_AVAIL=$AVAIL_KB
                RECOMMENDED_PATH=$path
            fi
        else
            echo -e "${YELLOW}[!]${NC} $path: ${AVAIL_HUMAN} 可用 (空间不足)"
        fi
    fi
done

echo ""
echo "3. 块设备信息:"
echo "----------------------------------------"
lsblk -o NAME,SIZE,TYPE,MOUNTPOINT 2>/dev/null | grep -E "disk|part|lvm" || echo "无法获取块设备信息"

echo ""
echo "========================================"
echo "  推荐配置"
echo "========================================"

if [ -n "$RECOMMENDED_PATH" ]; then
    AVAIL_HUMAN=$(df -h "$RECOMMENDED_PATH" 2>/dev/null | tail -1 | awk '{print $4}')
    echo -e "${CYAN}推荐模型存储路径: ${GREEN}${RECOMMENDED_PATH}${NC}"
    echo -e "${CYAN}可用空间: ${GREEN}${AVAIL_HUMAN}${NC}"
    echo ""
    echo "建议的目录结构:"
    echo "  ${RECOMMENDED_PATH}/models/     # 模型权重"
    echo "  ${RECOMMENDED_PATH}/logs/       # 日志文件"
    echo ""
    echo "创建目录命令:"
    echo "  mkdir -p ${RECOMMENDED_PATH}/models ${RECOMMENDED_PATH}/logs"
    echo ""
    echo "Docker挂载参数:"
    echo "  -v ${RECOMMENDED_PATH}/models:/models"
else
    echo -e "${YELLOW}警告: 未找到可用空间超过 ${MIN_SPACE_GB}GB 的存储路径${NC}"
    echo "请手动检查并挂载大容量存储"
fi

echo ""
echo "========================================"

# 输出环境变量设置建议
if [ -n "$RECOMMENDED_PATH" ]; then
    echo ""
    echo "可以将以下变量添加到环境中:"
    echo "  export MODEL_PATH=${RECOMMENDED_PATH}/models"
    echo "  export LOG_PATH=${RECOMMENDED_PATH}/logs"
fi
