# MindIE 配置示例

MindIE服务配置文件位于 `/usr/local/Ascend/mindie/latest/mindie-service/conf/config.json`

## Qwen2.5-7B 单卡配置

```json
{
  "OtherParam": {
    "ResourceParam": {
      "cacheBlockSize": 128
    },
    "LogParam": {
      "logLevel": "Info",
      "logPath": "/root/mindie"
    },
    "ServeParam": {
      "ipAddress": "0.0.0.0",
      "port": 1025,
      "maxLinkNum": 1000,
      "httpsEnabled": false
    }
  },
  "WorkFlowParam": {
    "TemplateParam": {
      "templateType": "Standard"
    }
  },
  "ModelDeployParam": {
    "maxSeqLen": 4096,
    "maxInputTokenLen": 2048,
    "truncation": true,
    "npuDeviceIds": [[0]],
    "ModelParam": [
      {
        "modelInstanceType": "Standard",
        "modelName": "qwen2.5-7b",
        "modelWeightPath": "/models/Qwen2.5-7B-Instruct",
        "worldSize": 1,
        "cpuMemSize": 5,
        "npuMemSize": 20,
        "backendType": "atb"
      }
    ]
  },
  "ScheduleParam": {
    "maxPrefillBatchSize": 50,
    "maxPrefillTokens": 8192,
    "prefillTimeMsPerReq": 150,
    "prefillPolicyType": 0,
    "decodeTimeMsPerReq": 50,
    "decodePolicyType": 0,
    "maxBatchSize": 200,
    "maxIterTimes": 1024,
    "maxPreemptCount": 0,
    "supportSelectBatch": true,
    "maxQueueDelayMicroseconds": 5000
  }
}
```

## Qwen2.5-7B 双卡配置

```json
{
  "OtherParam": {
    "ResourceParam": {
      "cacheBlockSize": 128
    },
    "LogParam": {
      "logLevel": "Info",
      "logPath": "/root/mindie"
    },
    "ServeParam": {
      "ipAddress": "0.0.0.0",
      "port": 1025,
      "maxLinkNum": 1000,
      "httpsEnabled": false
    }
  },
  "WorkFlowParam": {
    "TemplateParam": {
      "templateType": "Standard"
    }
  },
  "ModelDeployParam": {
    "maxSeqLen": 8192,
    "maxInputTokenLen": 4096,
    "truncation": true,
    "npuDeviceIds": [[0, 1]],
    "ModelParam": [
      {
        "modelInstanceType": "Standard",
        "modelName": "qwen2.5-7b",
        "modelWeightPath": "/models/Qwen2.5-7B-Instruct",
        "worldSize": 2,
        "cpuMemSize": 5,
        "npuMemSize": 20,
        "backendType": "atb"
      }
    ]
  },
  "ScheduleParam": {
    "maxPrefillBatchSize": 50,
    "maxPrefillTokens": 8192,
    "prefillTimeMsPerReq": 150,
    "prefillPolicyType": 0,
    "decodeTimeMsPerReq": 50,
    "decodePolicyType": 0,
    "maxBatchSize": 200,
    "maxIterTimes": 1024,
    "maxPreemptCount": 0,
    "supportSelectBatch": true,
    "maxQueueDelayMicroseconds": 5000
  }
}
```

## Qwen2.5-72B 8卡配置

```json
{
  "OtherParam": {
    "ResourceParam": {
      "cacheBlockSize": 128
    },
    "LogParam": {
      "logLevel": "Info",
      "logPath": "/root/mindie"
    },
    "ServeParam": {
      "ipAddress": "0.0.0.0",
      "port": 1025,
      "maxLinkNum": 1000,
      "httpsEnabled": false
    }
  },
  "WorkFlowParam": {
    "TemplateParam": {
      "templateType": "Standard"
    }
  },
  "ModelDeployParam": {
    "maxSeqLen": 4096,
    "maxInputTokenLen": 2048,
    "truncation": true,
    "npuDeviceIds": [[0, 1, 2, 3, 4, 5, 6, 7]],
    "ModelParam": [
      {
        "modelInstanceType": "Standard",
        "modelName": "qwen2.5-72b",
        "modelWeightPath": "/models/Qwen2.5-72B-Instruct",
        "worldSize": 8,
        "cpuMemSize": 5,
        "npuMemSize": 10,
        "backendType": "atb"
      }
    ]
  },
  "ScheduleParam": {
    "maxPrefillBatchSize": 50,
    "maxPrefillTokens": 8192,
    "prefillTimeMsPerReq": 150,
    "prefillPolicyType": 0,
    "decodeTimeMsPerReq": 50,
    "decodePolicyType": 0,
    "maxBatchSize": 100,
    "maxIterTimes": 1024,
    "maxPreemptCount": 0,
    "supportSelectBatch": true,
    "maxQueueDelayMicroseconds": 5000
  }
}
```

## 参数说明

### ModelDeployParam

| 参数 | 说明 | 取值建议 |
|------|------|----------|
| `maxSeqLen` | 最大序列长度（输入+输出） | 2048-32768，视模型和显存 |
| `maxInputTokenLen` | 最大输入token长度 | 通常为maxSeqLen的一半 |
| `truncation` | 是否截断超长输入 | true |
| `npuDeviceIds` | NPU设备ID列表 | [[0]] 单卡, [[0,1,2,3,4,5,6,7]] 8卡 |

### ModelParam

| 参数 | 说明 | 取值建议 |
|------|------|----------|
| `modelInstanceType` | 模型实例类型 | "Standard" |
| `modelName` | 模型名称（API调用时使用） | 自定义，如 "qwen2.5-7b" |
| `modelWeightPath` | 模型权重路径 | 容器内绝对路径 |
| `worldSize` | 并行卡数 | 与npuDeviceIds数量一致 |
| `cpuMemSize` | CPU内存预留(GB) | 5-10 |
| `npuMemSize` | NPU显存预留(GB) | 根据模型大小调整 |
| `backendType` | 后端类型 | "atb" |

### npuMemSize 计算参考

910B单卡32GB显存，系统占用约2-3GB，公式：
```
npuMemSize ≈ (32 - 3 - 模型权重/卡数) * 0.8
```

| 模型 | 权重大小(FP16) | 8卡npuMemSize |
|------|---------------|---------------|
| 7B   | ~14GB         | 20 |
| 14B  | ~28GB         | 18 |
| 32B  | ~64GB         | 15 |
| 72B  | ~144GB        | 10 |

### ServeParam

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `ipAddress` | 监听地址 | "0.0.0.0" |
| `port` | 服务端口 | 1025 |
| `maxLinkNum` | 最大连接数 | 1000 |
| `httpsEnabled` | 是否启用HTTPS | false |

### ScheduleParam

| 参数 | 说明 | 默认值 |
|------|------|--------|
| `maxPrefillBatchSize` | 预填充最大批次 | 50 |
| `maxBatchSize` | 最大批次大小 | 200 |
| `maxIterTimes` | 最大迭代次数 | 1024 |

## 模型权重要求

### config.json 修改

某些模型需要修改 `config.json` 中的 `torch_dtype`：

```json
{
  "torch_dtype": "float16"
}
```

> 注意：910B 不支持 `bfloat16`，需要改为 `float16`

### 支持的模型架构

MindIE 支持的主流模型包括：
- Qwen / Qwen2 / Qwen2.5 系列
- LLaMA / LLaMA2 / LLaMA3 系列
- ChatGLM / ChatGLM2 / ChatGLM3 系列
- Baichuan / Baichuan2 系列
- DeepSeek 系列
- InternLM 系列
