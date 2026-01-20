# 📦 微服务中间件Helm部署包

**版本**: 0.1.0  
**发布日期**: 2024年1月  
**适用于**: Kubernetes 1.20+

---

## 🎯 项目概述

本Helm chart用于在Kubernetes环境中**一键部署**完整的微服务中间件栈，包括：

| 中间件 | 版本 | 用途 |
|-------|------|------|
| **MySQL** | 8.0 | 数据存储（Nacos、Seata） |
| **Nacos** | v2.2.0 | 服务注册与配置中心 |
| **Seata** | 1.7.0 | 分布式事务协调 |
| **RabbitMQ** | 3.12 | 消息队列（支持延时队列） |
| **Redis** | 7.0 | 缓存服务 |

---

## ✨ 核心特性

✅ **一键部署** - 所有服务自动部署和初始化  
✅ **资源优化** - 最小化资源占用，保证稳定运行  
✅ **数据持久化** - 使用managed-nfs-storage确保数据安全  
✅ **高可用** - 支持副本扩展和故障转移  
✅ **自动初始化** - MySQL自动初始化Nacos和Seata数据库  
✅ **Ingress支持** - 为Nacos提供稳定的VIP访问  
✅ **生产就绪** - 包含健康检查、日志输出和资源限制  
✅ **简单管理** - Helm upgrade/uninstall等标准操作  

---

## 📖 文档导航

### 🚀 快速开始（5分钟）
👉 **[QUICK_START.md](QUICK_START.md)** ← 从这里开始！

### 📚 详细文档

| 文档 | 说明 | 推荐阅读 |
|-----|------|--------|
| **[README.md](README.md)** | 完整使用指南 | ⭐⭐⭐⭐⭐ |
| **[DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md)** | 部署步骤和故障排查 | ⭐⭐⭐⭐ |
| **[CONFIG_DETAILS.md](CONFIG_DETAILS.md)** | 各服务配置详解 | ⭐⭐⭐ |
| **[COMMANDS.md](COMMANDS.md)** | 常用命令速查表 | ⭐⭐⭐⭐ |
| **[STRUCTURE.md](STRUCTURE.md)** | 项目结构说明 | ⭐⭐ |

---

## 🎬 快速开始（5分钟）

### 1️⃣ 前置条件检查
```bash
# 验证Kubernetes集群和必要组件
kubectl cluster-info
kubectl get storageclass | grep managed-nfs-storage
kubectl get ns | grep ingress-nginx
```

### 2️⃣ 安装
```bash
# Linux/Mac
bash install.sh

# Windows PowerShell
.\install.ps1

# 或手动安装
helm install middleware ./middleware-helm -n default
```

### 3️⃣ 验证
```bash
# 等待所有Pod就绪
kubectl get pods -n default -w

# 运行验证脚本
bash verify.sh default
```

### 4️⃣ 访问服务
```bash
# Nacos (需要端口转发)
kubectl port-forward service/nacos 8848:8848 -n default
# 访问: http://localhost:8848/nacos

# RabbitMQ管理界面
kubectl port-forward service/rabbitmq 15672:15672 -n default
# 访问: http://localhost:15672
```

更详细的步骤见 **[QUICK_START.md](QUICK_START.md)**

---

## 📁 项目结构

```
middleware-helm/
├── Chart.yaml                    # Helm Chart元数据
├── values.yaml                   # 默认配置（重要！）
├── custom-values.yaml            # 自定义配置示例
│
├── README.md                     # ⭐ 完整文档入门
├── QUICK_START.md                # ⭐ 5分钟快速开始
├── DEPLOYMENT_GUIDE.md           # 详细部署指南
├── CONFIG_DETAILS.md             # 配置详解
├── COMMANDS.md                   # 常用命令
├── STRUCTURE.md                  # 目录结构
│
├── install.sh                    # Linux/Mac安装脚本
├── install.ps1                   # Windows安装脚本
├── verify.sh                     # 验证脚本
│
├── templates/                    # Kubernetes资源模板
│   ├── mysql.yaml
│   ├── nacos.yaml
│   ├── seata.yaml
│   ├── rabbitmq.yaml
│   ├── redis.yaml
│   └── ingress-mysql.yaml
│
└── LICENSE                       # MIT许可证
```

---

## 🔧 核心配置

### values.yaml主要参数

```yaml
# 全局设置
global:
  namespace: default
  imagePullPolicy: IfNotPresent

# MySQL配置
mysql:
  persistence:
    size: 10Gi                    # 存储大小
  auth:
    rootPassword: "root123456"

# Nacos配置
nacos:
  replicaCount: 1                 # 副本数（可改为3做高可用）
  mode: standalone

# Seata配置
seata:
  replicaCount: 1

# RabbitMQ配置
rabbitmq:
  auth:
    password: "guest"

# Redis配置
redis:
  persistence:
    size: 2Gi
```

### 修改配置

**方式1**: 编辑values.yaml，然后：
```bash
helm upgrade middleware ./middleware-helm -n default
```

**方式2**: 创建custom-values.yaml，然后：
```bash
helm install middleware ./middleware-helm -n default -f custom-values.yaml
```

**方式3**: 使用--set参数：
```bash
helm install middleware ./middleware-helm -n default \
  --set mysql.persistence.size=20Gi \
  --set nacos.replicaCount=3
```

---

## 📊 资源占用

### 初始部署（单副本）
```
总CPU请求: ~550m
总内存请求: ~1.3Gi
总存储: ~12Gi (MySQL 10Gi + Redis 2Gi)
```

### 高可用部署（生产推荐）
```
总CPU请求: ~1000m
总内存请求: ~3Gi
总存储: ~50Gi+
```

---

## 🌐 服务访问

### 内部访问（Pod间通信）
```
MySQL:     mysql:3306
Nacos:     nacos:8848
Seata:     seata:8091
RabbitMQ:  rabbitmq:5672 (AMQP), rabbitmq:15672 (Management)
Redis:     redis:6379
```

### 外部访问
```bash
# 通过kubectl端口转发
kubectl port-forward service/<service> <local-port>:<remote-port> -n default

# 例如：访问Nacos
kubectl port-forward service/nacos 8848:8848 -n default
# 然后访问: http://localhost:8848/nacos
```

### Ingress访问
- Nacos: `http://nacos.local/` (需在hosts中配置)
- MySQL: `mysql.local` (不推荐HTTP访问)

---

## 🚀 常用操作

### 安装
```bash
helm install middleware ./middleware-helm -n default
```

### 升级
```bash
helm upgrade middleware ./middleware-helm -n default
```

### 查看配置
```bash
helm get values middleware -n default
```

### 查看部署清单
```bash
helm get manifest middleware -n default
```

### 卸载
```bash
# 保留数据卸载
helm uninstall middleware -n default

# 完全清理（删除PVC）
kubectl delete pvc --all -n default
```

### 验证
```bash
bash verify.sh default
kubectl get pods -n default
kubectl logs deployment/nacos -n default
```

### 扩容
```bash
# 扩展Nacos到3副本
helm upgrade middleware ./middleware-helm -n default --set nacos.replicaCount=3
```

---

## 🔍 故障排查

### 快速诊断
```bash
# 查看Pod状态
kubectl get pods -n default

# 查看Pod详情和事件
kubectl describe pod <pod-name> -n default

# 查看服务日志
kubectl logs deployment/<service> -n default

# 查看最近事件
kubectl get events -n default --sort-by='.lastTimestamp'
```

### 常见问题

| 问题 | 解决方案 |
|-----|--------|
| Pod Pending | 检查StorageClass是否存在: `kubectl get sc` |
| Pod CrashLoopBackOff | 查看日志: `kubectl logs <pod-name>` |
| 无法连接数据库 | 检查MySQL是否运行: `kubectl logs deployment/mysql` |
| Nacos无法启动 | 等待MySQL初始化: `kubectl describe pod <nacos-pod>` |

更多故障排查详见 **[DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md#故障排查指南)**

---

## 📋 检查清单

### 部署前
- [ ] Kubernetes集群已就绪
- [ ] kubectl已配置
- [ ] Helm已安装 (v3+)
- [ ] managed-nfs-storage已安装
- [ ] ingress-nginx已启用
- [ ] 集群资源充足（至少2Gi内存）

### 部署中
- [ ] 运行安装脚本或helm install命令
- [ ] 等待所有Pod变为Running状态
- [ ] 运行verify.sh验证部署
- [ ] 检查所有服务健康状态

### 部署后
- [ ] 访问Nacos验证运行
- [ ] 测试MySQL连接
- [ ] 检查Redis连接
- [ ] 检查RabbitMQ管理界面
- [ ] 查看各Pod日志确认无错误

---

## 🔐 安全建议

1. **修改默认密码**
   - MySQL root密码
   - RabbitMQ guest密码
   - 在values.yaml中配置

2. **启用Nacos认证**
   ```yaml
   nacos:
     env:
       NACOS_AUTH_ENABLE: "true"
   ```

3. **配置NetworkPolicy**
   - 限制Pod间通信
   - 仅允许必要的流量

4. **定期备份**
   - MySQL数据
   - Redis数据
   - 配置文件

---

## 📞 支持和反馈

### 需要帮助？

1. **查看文档**: 相关问题的答案通常在README或DEPLOYMENT_GUIDE中
2. **查看日志**: `kubectl logs deployment/<service> -n default`
3. **快速命令**: 参考 [COMMANDS.md](COMMANDS.md)
4. **故障排查**: 参考 [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md#故障排查指南)

### 常见问题解答

**Q: 如何升级中间件版本？**  
A: 编辑values.yaml中的image.tag，然后执行`helm upgrade`

**Q: 如何增加副本数做高可用？**  
A: 修改replicaCount: 3，然后执行`helm upgrade`

**Q: 如何修改存储大小？**  
A: 修改persistence.size，然后执行`helm upgrade`

**Q: 如何完全删除部署？**  
A: `helm uninstall middleware -n default && kubectl delete pvc --all -n default`

**Q: 如何访问Nacos？**  
A: `kubectl port-forward service/nacos 8848:8848`，然后访问`http://localhost:8848/nacos`

---

## 📈 性能指标

### 部署规模
- 中间件数: 5
- Pod总数: 5 (初始)
- 可支持副本数: 最多10+

### 资源占用
- CPU: 550m ~ 2000m+
- 内存: 1.3Gi ~ 4Gi+
- 存储: 12Gi ~ 100Gi+

### 响应时间
- 部署完成时间: 2-3分钟
- 服务就绪时间: 3-5分钟
- 升级完成时间: 1-2分钟

---

## 🎓 学习资源

### 必读文档
1. [QUICK_START.md](QUICK_START.md) - 5分钟快速开始
2. [README.md](README.md) - 完整使用指南
3. [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) - 部署和故障排查

### 参考文档
4. [CONFIG_DETAILS.md](CONFIG_DETAILS.md) - 详细配置说明
5. [COMMANDS.md](COMMANDS.md) - 常用命令速查
6. [STRUCTURE.md](STRUCTURE.md) - 项目结构

---

## 📝 更新日志

### v0.1.0 (2024-01-20)
- ✅ 初始发布
- ✅ 支持MySQL、Nacos、Seata、RabbitMQ、Redis
- ✅ 完整的文档和脚本
- ✅ 一键安装和验证

---

## 📄 License

MIT License - 详见 [LICENSE](LICENSE) 文件

---

## 🚀 开始部署

### 现在就开始吧！

**推荐路径**:
1. 阅读 [QUICK_START.md](QUICK_START.md) (5分钟)
2. 运行 `bash install.sh` 或 `.\install.ps1` (2分钟)
3. 运行 `bash verify.sh` 验证 (1分钟)
4. 查看 [README.md](README.md) 了解更多 (10分钟)

**总耗时**: 约20分钟即可拥有完整的微服务中间件栈！

---

**准备好了吗？让我们开始吧！** 🎉

👉 **下一步: [QUICK_START.md](QUICK_START.md)**
