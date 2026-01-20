# Helm Chart 目录结构说明

```
middleware-helm/
├── Chart.yaml                    # Helm Chart元数据
├── values.yaml                   # 默认配置文件
├── custom-values.yaml            # 自定义配置示例
├── .helmignore                   # Helm打包忽略文件
├── LICENSE                       # MIT许可证
│
├── README.md                     # 📖 主要使用文档（必读）
├── DEPLOYMENT_GUIDE.md           # 📋 详细部署指南
├── CONFIG_DETAILS.md             # ⚙️  配置详解文档
├── COMMANDS.md                   # 🔧 快速命令参考
│
├── install.sh                    # 🚀 Linux/Mac安装脚本
├── install.ps1                   # 🚀 Windows PowerShell安装脚本
├── verify.sh                     # ✅ 验证部署脚本
│
├── templates/                    # Kubernetes模板文件
│   ├── mysql.yaml                # MySQL部署配置
│   ├── nacos.yaml                # Nacos部署配置
│   ├── seata.yaml                # Seata部署配置
│   ├── rabbitmq.yaml             # RabbitMQ部署配置
│   ├── redis.yaml                # Redis部署配置
│   └── ingress-mysql.yaml        # MySQL Ingress配置
│
└── sql/                          # 初始化SQL脚本目录
    └── (通过ConfigMap管理)

```

## 文件说明

### 核心配置文件

| 文件 | 说明 |
|-----|------|
| `Chart.yaml` | Helm Chart的元数据，定义名称、版本等 |
| `values.yaml` | 所有配置的默认值，可通过 `-f` 覆盖 |
| `custom-values.yaml` | 自定义配置示例，用于特定部署场景 |

### 模板文件

所有Kubernetes资源定义在 `templates/` 目录：

- **mysql.yaml**: 包含PVC、Secret、ConfigMap、Deployment、Service
- **nacos.yaml**: 包含ConfigMap（SQL Schema）、Deployment、Service、Ingress
- **seata.yaml**: 包含ConfigMap、Deployment、Service
- **rabbitmq.yaml**: 包含Secret、ConfigMap、Deployment、Service
- **redis.yaml**: 包含PVC、ConfigMap、Deployment、Service
- **ingress-mysql.yaml**: MySQL的Ingress配置

### 文档文件

| 文档 | 用途 |
|-----|------|
| `README.md` | 快速开始指南，包含基本概念和常见问题 |
| `DEPLOYMENT_GUIDE.md` | 详细部署步骤、架构图、故障排查 |
| `CONFIG_DETAILS.md` | 每个中间件的详细配置说明 |
| `COMMANDS.md` | 常用kubectl和helm命令速查表 |

### 脚本文件

| 脚本 | 说明 |
|-----|------|
| `install.sh` | Linux/Mac自动安装脚本，包含检查和验证 |
| `install.ps1` | Windows PowerShell自动安装脚本 |
| `verify.sh` | 部署后验证脚本，检查所有服务健康状态 |

## 快速开始步骤

### 1️⃣ 阅读文档
```bash
# 了解项目结构和基本概念
cat README.md

# 了解部署流程
cat DEPLOYMENT_GUIDE.md
```

### 2️⃣ 准备环境
```bash
# 检查集群准备
kubectl cluster-info
kubectl get storageclass
```

### 3️⃣ 自定义配置（可选）
```bash
# 编辑自定义配置
vim custom-values.yaml
```

### 4️⃣ 安装
```bash
# Linux/Mac
bash install.sh default middleware

# Windows PowerShell
.\install.ps1 -Namespace default -ReleaseName middleware

# 或手动安装
helm install middleware ./middleware-helm -n default
```

### 5️⃣ 验证
```bash
# 验证部署
bash verify.sh default

# 查看Pod状态
kubectl get pods -n default -w
```

### 6️⃣ 快速命令
```bash
# 查看常用命令
cat COMMANDS.md

# 查看详细配置
cat CONFIG_DETAILS.md
```

## 配置修改流程

### 修改某个服务的配置

1. **编辑values.yaml或创建custom-values.yaml**
```yaml
# 例如：增加Nacos副本数
nacos:
  replicaCount: 3
```

2. **执行升级**
```bash
helm upgrade middleware ./middleware-helm -n default -f custom-values.yaml
```

3. **验证更改**
```bash
kubectl get pods -n default
helm get values middleware -n default
```

## 常见场景

### 生产部署
```bash
# 使用生产级资源配置
helm install middleware ./middleware-helm -n production \
  --set mysql.resources.limits.memory=4Gi \
  --set nacos.replicaCount=3 \
  --set seata.replicaCount=2 \
  --set mysql.persistence.size=50Gi \
  --set redis.persistence.size=10Gi
```

### 开发部署
```bash
# 使用最小资源配置（默认values.yaml）
helm install middleware ./middleware-helm -n dev
```

### 高可用部署
```bash
# 创建ha-values.yaml并部署
helm install middleware ./middleware-helm -n default -f ha-values.yaml
```

### 升级中间件版本
```bash
# 修改values.yaml中对应的image.tag，然后升级
helm upgrade middleware ./middleware-helm -n default
```

## 故障排查快速链接

- 查看Pod日志: `kubectl logs deployment/<service> -n default`
- 进入Pod调试: `kubectl exec -it deployment/<service> -n default -- bash`
- 查看事件: `kubectl get events -n default --sort-by='.lastTimestamp'`
- 查看资源使用: `kubectl top pods -n default`

详细故障排查见 [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md#故障排查指南) 和 [COMMANDS.md](COMMANDS.md#故障排查)

## 数据备份恢复

### MySQL备份
```bash
kubectl exec deployment/mysql -n default -- \
  mysqldump -u root -p'root123456' --all-databases > backup.sql
```

### MySQL恢复
```bash
kubectl exec -i deployment/mysql -n default -- \
  mysql -u root -p'root123456' < backup.sql
```

## 卸载和清理

### 保留数据卸载
```bash
# 仅卸载Helm release，数据保留在PVC
helm uninstall middleware -n default
```

### 完全清理（删除所有数据）
```bash
# 卸载Helm
helm uninstall middleware -n default

# 删除PVC（谨慎！会删除所有数据）
kubectl delete pvc --all -n default

# 删除Namespace（可选）
kubectl delete namespace default
```

## 关键概念

### Helm Chart
- 打包的Kubernetes应用定义
- 包含模板文件、配置文件和文档
- 支持参数化部署和版本控制

### values.yaml
- Chart的配置中心
- 所有可配置项都定义在这里
- 可通过 `-f` 覆盖或通过 `--set` 指定单个值

### Templates
- Kubernetes资源的Go模板
- 使用值文件中的变量
- 支持条件判断和循环

### Ingress
- Kubernetes网络入口
- 提供HTTP/HTTPS路由
- 本部署中为Nacos和MySQL提供访问点

### PersistentVolume (PV) 和 PersistentVolumeClaim (PVC)
- 持久化存储抽象
- PVC绑定到StorageClass后动态创建PV
- 本部署使用managed-nfs-storage

## 扩展和定制

### 添加新的中间件
1. 在values.yaml中添加配置
2. 在templates/中创建YAML文件
3. 测试: `helm template middleware ./middleware-helm`

### 修改资源限制
编辑values.yaml中的resources部分

### 修改存储大小
编辑values.yaml中的persistence.size

### 修改镜像版本
编辑values.yaml中的image.tag

## 支持的操作

✅ `helm install` - 安装新部署  
✅ `helm upgrade` - 升级已有部署  
✅ `helm uninstall` - 卸载部署  
✅ `helm list` - 列出部署  
✅ `helm history` - 查看版本历史  
✅ `helm rollback` - 回滚版本  
✅ `helm get values` - 查看配置  
✅ `helm get manifest` - 查看渲染后的模板  
✅ `helm lint` - 验证Chart  
✅ `helm template` - 本地生成模板  

## 性能指标

### 部署规模
- 中间件数: 5 (MySQL, Nacos, Seata, RabbitMQ, Redis)
- Pod数: 5 (各1副本，可扩展)
- PVC数: 2 (MySQL 10Gi, Redis 2Gi)

### 资源占用 (初始)
- 总CPU请求: ~550m
- 总内存请求: ~1.3Gi
- 总存储: ~12Gi

### 扩展性
- 水平扩展: 支持 (修改replicaCount)
- 垂直扩展: 支持 (修改resources)
- 存储扩展: 支持 (修改persistence.size)

## 下一步

1. **阅读完整文档**: 详见 [README.md](README.md)
2. **了解部署流程**: 详见 [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md)
3. **掌握配置细节**: 详见 [CONFIG_DETAILS.md](CONFIG_DETAILS.md)
4. **学习快速命令**: 详见 [COMMANDS.md](COMMANDS.md)
5. **开始部署**: 运行 `bash install.sh` 或 `.\install.ps1`

---

有任何问题？查看相应的文档文件或使用 `helm` 的 `--help` 标志获取更多信息。
