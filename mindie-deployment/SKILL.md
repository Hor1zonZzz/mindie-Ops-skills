---
name: mindie-deployment
description: |
  华为昇腾MindIE推理引擎自动化部署技能。适用于在昇腾910B3 NPU服务器上部署大语言模型推理服务。
  使用场景：(1) SSH连接新服务器后的环境检查与配置，(2) MindIE Docker容器部署，
  (3) 从ModelScope下载Qwen系列模型，(4) 配置并启动MindIE推理服务，(5) 服务测试验证。
  触发条件：用户提到"昇腾部署"、"MindIE"、"910B"、"NPU推理"、"华为推理引擎"等关键词。
---

# MindIE Deployment Skill

华为昇腾910B3 NPU上部署MindIE推理服务的自动化指南。

## 部署流程概览

```
SSH连接 → 环境检查 → 存储探测 → Docker配置 → 拉取镜像 → 启动容器 → 下载模型 → 配置服务 → 启动测试
```

## Step 1: 环境检查

SSH连接服务器后，运行 `scripts/check_env.sh` 或手动执行以下检查：

```bash
# 1. 系统架构（期望：aarch64）
uname -m

# 2. 操作系统
cat /etc/os-release | grep -E "^(NAME|VERSION)="

# 3. NPU状态（核心检查）
npu-smi info

# 4. NPU详细信息
npu-smi info -l

# 5. 驱动版本
cat /usr/local/Ascend/driver/version.info 2>/dev/null || echo "Driver info not found"

# 6. Docker状态
docker --version && systemctl is-active docker

# 7. 磁盘空间
df -h
lsblk
```

**检查要点：**
- `npu-smi info` 必须正常显示NPU卡信息，Health状态为OK
- 确认NPU型号包含 `910B` 字样
- Docker服务必须运行中
- 确认有足够磁盘空间（模型+镜像通常需要100GB+）

## Step 2: 存储路径探测

运行 `scripts/detect_storage.sh` 自动探测大容量存储：

```bash
# 列出所有挂载点及容量，按容量降序
df -h --output=target,size,avail | tail -n +2 | sort -k2 -hr

# 检查常见大存储路径
for p in /data /models /home /mnt/data /opt; do
  [ -d "$p" ] && echo "$p: $(df -h $p | tail -1 | awk '{print $4}') available"
done
```

选择可用空间最大的路径作为 `MODEL_PATH`（模型存储）和 `WORK_PATH`（工作目录）。

## Step 3: Docker镜像登录与拉取

### 登录华为镜像仓库

```bash
docker login -u <username> swr.cn-south-1.myhuaweicloud.com
# 输入密码（从昇腾社区获取）
```

### 拉取MindIE镜像

910B3服务器使用 `800I-A2` 系列镜像：

```bash
# 最新版本示例（根据实际提供的镜像路径调整）
docker pull swr.cn-south-1.myhuaweicloud.com/ascendhub/mindie:2.1.RC2-800I-A2-py311-openeuler24.03-lts
```

**镜像命名规则：** `mindie:<version>-800I-A2-<python>-<os>-<arch>`

## Step 4: 启动Docker容器

根据NPU卡数量调整 `--device` 参数：

```bash
# 设置变量
CONTAINER_NAME="mindie-server"
IMAGE="swr.cn-south-1.myhuaweicloud.com/ascendhub/mindie:2.1.RC2-800I-A2-py311-openeuler24.03-lts"
MODEL_PATH="/data/models"  # 替换为实际路径

# 启动容器（8卡示例）
docker run -itd \
  --name ${CONTAINER_NAME} \
  --net=host \
  --ipc=host \
  --shm-size=16g \
  --privileged \
  --device=/dev/davinci0 \
  --device=/dev/davinci1 \
  --device=/dev/davinci2 \
  --device=/dev/davinci3 \
  --device=/dev/davinci4 \
  --device=/dev/davinci5 \
  --device=/dev/davinci6 \
  --device=/dev/davinci7 \
  --device=/dev/davinci_manager \
  --device=/dev/hisi_hdc \
  --device=/dev/devmm_svm \
  -v /usr/local/Ascend/driver:/usr/local/Ascend/driver:ro \
  -v /usr/local/sbin:/usr/local/sbin:ro \
  -v /usr/local/dcmi:/usr/local/dcmi:ro \
  -v ${MODEL_PATH}:/models \
  ${IMAGE} \
  bash

# 进入容器
docker exec -it ${CONTAINER_NAME} bash
```

**设备挂载说明：**
- `/dev/davinci0-7`：NPU设备，按实际卡数调整
- `/dev/davinci_manager`、`/dev/hisi_hdc`、`/dev/devmm_svm`：必需的管理设备
- 驱动目录必须只读挂载

## Step 5: 容器内环境验证

```bash
# 进入容器后验证
npu-smi info

# 检查CANN版本
cat /usr/local/Ascend/ascend-toolkit/latest/version.cfg

# 加载环境变量（部分镜像需要）
source /usr/local/Ascend/ascend-toolkit/set_env.sh 2>/dev/null
source /usr/local/Ascend/mindie/set_env.sh 2>/dev/null
```

## Step 6: 下载模型（后台运行）

使用screen/tmux后台下载，防止SSH断开导致中断：

```bash
# 安装screen（如果没有）
yum install -y screen || apt install -y screen

# 创建后台会话
screen -S model_download

# 在screen中下载模型
pip install modelscope -i https://pypi.tuna.tsinghua.edu.cn/simple

# Qwen模型下载示例
modelscope download --model Qwen/Qwen2.5-7B-Instruct --local_dir /models/Qwen2.5-7B-Instruct

# 按 Ctrl+A 然后 D 分离会话
# 重新连接: screen -r model_download
```

**常用Qwen模型：**
- `Qwen/Qwen2.5-7B-Instruct`
- `Qwen/Qwen2.5-14B-Instruct`
- `Qwen/Qwen2.5-32B-Instruct`
- `Qwen/Qwen2.5-72B-Instruct`

## Step 7: 配置MindIE服务

编辑配置文件：

```bash
vi /usr/local/Ascend/mindie/latest/mindie-service/conf/config.json
```

参考 `references/config_examples.md` 中的配置模板。核心参数：

```json
{
  "ModelDeployParam": {
    "maxSeqLen": 4096,
    "npuDeviceIds": [[0,1,2,3,4,5,6,7]],
    "ModelParam": [{
      "modelInstanceType": "Standard",
      "modelName": "qwen2.5-7b",
      "modelWeightPath": "/models/Qwen2.5-7B-Instruct",
      "worldSize": 8,
      "backendType": "atb"
    }]
  }
}
```

**关键参数说明：**
- `npuDeviceIds`：使用的NPU卡ID列表
- `worldSize`：并行卡数，必须与npuDeviceIds数量一致
- `modelWeightPath`：模型权重绝对路径
- `maxSeqLen`：最大序列长度

## Step 8: 启动服务

```bash
# 设置环境变量
export PYTHONPATH=/usr/local/Ascend/llm_model:$PYTHONPATH

# 启动MindIE服务
cd /usr/local/Ascend/mindie/latest/mindie-service/bin
./mindieservice_daemon

# 预期输出: Daemon start success!
```

后台运行：

```bash
nohup ./mindieservice_daemon > /root/mindie.log 2>&1 &
```

## Step 9: 服务测试

```bash
# 测试服务健康状态
curl http://127.0.0.1:1025/health

# 测试推理（OpenAI兼容接口）
curl http://127.0.0.1:1025/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{
    "model": "qwen2.5-7b",
    "messages": [{"role": "user", "content": "你好，请介绍一下你自己"}],
    "max_tokens": 256
  }'
```

## 快速参考

### NPU卡数与worldSize对照

| 模型规模 | 建议卡数 | worldSize | npuDeviceIds |
|---------|---------|-----------|--------------|
| 7B      | 1-2     | 1 或 2    | [[0]] 或 [[0,1]] |
| 14B     | 2-4     | 2 或 4    | [[0,1]] 或 [[0,1,2,3]] |
| 32B     | 4-8     | 4 或 8    | [[0,1,2,3]] 或 [[0,...,7]] |
| 72B     | 8       | 8         | [[0,1,2,3,4,5,6,7]] |

### 常用命令

```bash
# 查看NPU使用率
npu-smi info -t usages

# 查看容器日志
docker logs -f mindie-server

# 重启服务（容器内）
pkill -f mindieservice_daemon
./mindieservice_daemon

# 查看服务日志
tail -f /root/mindie/mindie-service.log
```

## 故障排查

参考 `references/troubleshooting.md` 获取常见问题解决方案。
