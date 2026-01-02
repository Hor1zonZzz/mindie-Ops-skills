#!/bin/bash
# MindIE 部署环境检查脚本
# 用于检查昇腾910B3服务器的部署环境

set -e

echo "========================================"
echo "  MindIE 部署环境检查"
echo "========================================"
echo ""

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

check_pass() {
    echo -e "${GREEN}[✓]${NC} $1"
}

check_fail() {
    echo -e "${RED}[✗]${NC} $1"
}

check_warn() {
    echo -e "${YELLOW}[!]${NC} $1"
}

# 1. 系统架构检查
echo "1. 系统架构检查"
ARCH=$(uname -m)
if [ "$ARCH" == "aarch64" ]; then
    check_pass "架构: $ARCH (ARM64)"
elif [ "$ARCH" == "x86_64" ]; then
    check_warn "架构: $ARCH (需要使用x86镜像)"
else
    check_fail "架构: $ARCH (不支持)"
fi
echo ""

# 2. 操作系统检查
echo "2. 操作系统检查"
if [ -f /etc/os-release ]; then
    OS_NAME=$(grep "^NAME=" /etc/os-release | cut -d'"' -f2)
    OS_VERSION=$(grep "^VERSION=" /etc/os-release | cut -d'"' -f2 2>/dev/null || echo "N/A")
    check_pass "系统: $OS_NAME $OS_VERSION"
else
    check_warn "无法读取系统信息"
fi
echo ""

# 3. NPU检查
echo "3. NPU状态检查"
if command -v npu-smi &> /dev/null; then
    NPU_INFO=$(npu-smi info 2>&1)
    if echo "$NPU_INFO" | grep -q "910B"; then
        NPU_COUNT=$(npu-smi info -l 2>/dev/null | grep -c "NPU ID" || echo "0")
        check_pass "检测到 910B NPU, 数量: $NPU_COUNT"
        
        # 检查健康状态
        if echo "$NPU_INFO" | grep -q "OK"; then
            check_pass "NPU健康状态: OK"
        else
            check_warn "部分NPU可能存在问题，请检查 npu-smi info 输出"
        fi
    else
        check_warn "未检测到910B NPU，请确认硬件"
    fi
else
    check_fail "npu-smi 命令不可用，驱动可能未安装"
fi
echo ""

# 4. 驱动检查
echo "4. Ascend驱动检查"
if [ -d "/usr/local/Ascend/driver" ]; then
    if [ -f "/usr/local/Ascend/driver/version.info" ]; then
        DRIVER_VERSION=$(cat /usr/local/Ascend/driver/version.info 2>/dev/null | head -1)
        check_pass "驱动已安装: $DRIVER_VERSION"
    else
        check_pass "驱动目录存在"
    fi
else
    check_fail "Ascend驱动目录不存在"
fi
echo ""

# 5. Docker检查
echo "5. Docker环境检查"
if command -v docker &> /dev/null; then
    DOCKER_VERSION=$(docker --version 2>/dev/null | awk '{print $3}' | tr -d ',')
    check_pass "Docker已安装: $DOCKER_VERSION"
    
    if systemctl is-active docker &> /dev/null; then
        check_pass "Docker服务运行中"
    else
        check_fail "Docker服务未运行，请执行: systemctl start docker"
    fi
else
    check_fail "Docker未安装"
fi
echo ""

# 6. 磁盘空间检查
echo "6. 磁盘空间检查"
echo "   主要分区可用空间:"
df -h | grep -E "^/dev" | awk '{printf "   %-20s %s available (total: %s)\n", $6, $4, $2}'
echo ""

# 7. 内存检查
echo "7. 内存检查"
TOTAL_MEM=$(free -h | awk '/^Mem:/ {print $2}')
AVAIL_MEM=$(free -h | awk '/^Mem:/ {print $7}')
check_pass "总内存: $TOTAL_MEM, 可用: $AVAIL_MEM"
echo ""

# 8. 必要设备文件检查
echo "8. 设备文件检查"
MISSING_DEVICES=""
for dev in /dev/davinci_manager /dev/hisi_hdc /dev/devmm_svm; do
    if [ -e "$dev" ]; then
        check_pass "$dev 存在"
    else
        check_fail "$dev 不存在"
        MISSING_DEVICES="$MISSING_DEVICES $dev"
    fi
done

# 检查davinci设备数量
DAVINCI_COUNT=$(ls /dev/davinci* 2>/dev/null | grep -c "davinci[0-9]" || echo "0")
if [ "$DAVINCI_COUNT" -gt 0 ]; then
    check_pass "检测到 $DAVINCI_COUNT 个davinci设备"
else
    check_fail "未检测到davinci设备"
fi
echo ""

# 总结
echo "========================================"
echo "  检查完成"
echo "========================================"
if [ -n "$MISSING_DEVICES" ]; then
    echo -e "${YELLOW}警告: 缺少设备文件:$MISSING_DEVICES${NC}"
    echo "可能需要重新安装驱动或重启服务器"
fi
