# MindIE 故障排查指南

## 常见问题与解决方案

### 1. NPU 相关问题

#### 问题：容器内 npu-smi 命令不可用

**错误信息：**
```
npu-smi: command not found
```

**解决方案：**
1. 检查驱动挂载：
```bash
# 确认容器启动时包含以下挂载
-v /usr/local/Ascend/driver:/usr/local/Ascend/driver:ro
-v /usr/local/sbin:/usr/local/sbin:ro
```

2. 设置环境变量：
```bash
export PATH=$PATH:/usr/local/sbin
export LD_LIBRARY_PATH=/usr/local/Ascend/driver/lib64:$LD_LIBRARY_PATH
```

#### 问题：DrvMngGetConsoleLogLevel failed

**错误信息：**
```
DrvMngGetConsoleLogLevel failed. (g_conLogLevel=3)
dcmi module initialize failed. ret is -800
```

**解决方案：**
1. 确认 `/usr/local/dcmi` 目录正确挂载：
```bash
-v /usr/local/dcmi:/usr/local/dcmi
```

2. 检查动态库路径：
```bash
export LD_LIBRARY_PATH=/usr/local/Ascend/driver/lib64/common:$LD_LIBRARY_PATH
```

#### 问题：NPU设备无法识别

**错误信息：**
```
No NPU device found
```

**解决方案：**
1. 检查设备是否正确挂载：
```bash
ls -la /dev/davinci*
```

2. 确认 docker run 包含所有必要设备：
```bash
--device=/dev/davinci0 \
--device=/dev/davinci_manager \
--device=/dev/hisi_hdc \
--device=/dev/devmm_svm
```

3. 检查宿主机 NPU 状态：
```bash
# 在宿主机执行
npu-smi info
```

### 2. MindIE 服务问题

#### 问题：服务启动失败 - 模型路径不存在

**错误信息：**
```
Model weight path does not exist
```

**解决方案：**
1. 检查配置文件中的路径是否为容器内路径
2. 确认模型目录正确挂载到容器内
3. 检查模型文件完整性

#### 问题：服务启动失败 - worldSize 不匹配

**错误信息：**
```
worldSize does not match npuDeviceIds
```

**解决方案：**
`worldSize` 必须等于 `npuDeviceIds` 数组中的设备数量：
```json
// 正确示例
"npuDeviceIds": [[0, 1, 2, 3]],
"worldSize": 4

// 错误示例
"npuDeviceIds": [[0, 1]],
"worldSize": 4  // 错误！应为2
```

#### 问题：显存不足 (NPU out of memory)

**错误信息：**
```
NPU out of memory / HCCL error / Memory allocation failed
```

**解决方案：**
1. 减小 `maxSeqLen`
2. 减小 `maxBatchSize`
3. 增加并行卡数
4. 使用量化模型

配置调整示例：
```json
{
  "ModelDeployParam": {
    "maxSeqLen": 2048,  // 降低
    ...
  },
  "ScheduleParam": {
    "maxBatchSize": 50,  // 降低
    ...
  }
}
```

#### 问题：Failed to set process group

**错误信息：**
```
[ERROR] Failed to set process group. errno is 2
```

**解决方案：**
添加 `--init` 或使用 `init: true`（docker-compose）：
```bash
docker run --init ...
```

### 3. 模型相关问题

#### 问题：bfloat16 不支持

**错误信息：**
```
EZ1001: weight not implemented for DT_BFLOAT16
```

**解决方案：**
修改模型目录下的 `config.json`：
```json
{
  "torch_dtype": "float16"  // 将 bfloat16 改为 float16
}
```

#### 问题：模型下载中断

**解决方案：**
1. 使用 screen/tmux 后台下载
2. ModelScope 支持断点续传：
```bash
# 重新执行相同命令会自动续传
modelscope download --model Qwen/Qwen2.5-7B-Instruct --local_dir /models/Qwen2.5-7B-Instruct
```

### 4. 网络与连接问题

#### 问题：服务无法外部访问

**解决方案：**
1. 确认使用 `--net=host` 模式
2. 检查防火墙：
```bash
# 查看防火墙状态
firewall-cmd --state
# 开放端口
firewall-cmd --add-port=1025/tcp --permanent
firewall-cmd --reload
```
3. 确认配置中 `ipAddress` 为 `"0.0.0.0"`

#### 问题：API请求超时

**解决方案：**
1. 检查模型是否正常加载
2. 查看服务日志：
```bash
tail -f /root/mindie/mindie-service.log
```
3. 降低并发请求数

### 5. Docker 相关问题

#### 问题：容器内网络不通

**解决方案：**
使用 `--net=host` 模式启动容器

#### 问题：共享内存不足

**错误信息：**
```
shm_open failed / Bus error
```

**解决方案：**
增加共享内存大小：
```bash
--shm-size=16g  # 或更大
```

## 日志查看

### 服务日志
```bash
# MindIE 服务日志
tail -f /root/mindie/mindie-service.log

# 系统日志
tail -f /var/log/npu/slog/host-0/*.log
```

### 容器日志
```bash
docker logs -f <container_name>
```

## 常用诊断命令

```bash
# NPU 状态
npu-smi info

# NPU 使用率
npu-smi info -t usages

# NPU 温度
npu-smi info -t temp

# 进程占用
npu-smi info -t proc

# 内存使用
free -h

# 磁盘使用
df -h

# 检查端口占用
netstat -tlnp | grep 1025

# 检查服务进程
ps aux | grep mindie
```

## 重置与清理

### 重启服务
```bash
# 停止服务
pkill -f mindieservice_daemon

# 清理残留
pkill -f python

# 重新启动
cd /usr/local/Ascend/mindie/latest/mindie-service/bin
./mindieservice_daemon
```

### 清理 NPU 缓存
```bash
# 重置 NPU 设备（需要 root 权限，谨慎使用）
npu-smi set -t reset -i <device_id>
```

### 清理 Docker
```bash
# 停止并删除容器
docker stop <container_name>
docker rm <container_name>

# 清理未使用镜像
docker image prune -a
```
