# 部署指南与最佳实践

## 部署前检查清单

- [ ] Kubernetes集群已就绪
- [ ] kubectl已安装并配置
- [ ] Helm已安装（v3+）
- [ ] 验证managed-nfs-storage StorageClass存在
- [ ] 验证ingress-nginx已安装
- [ ] 验证metallb已安装（可选，用于LoadBalancer）
- [ ] 检查集群节点资源充足（至少2Gi内存，1000m CPU）

## 部署步骤

### 1. 环境准备

```bash
# 检查Kubernetes集群信息
kubectl cluster-info
kubectl get nodes -o wide

# 检查StorageClass
kubectl get storageclass

# 检查Ingress Controller
kubectl get ns ingress-nginx
kubectl get ingress -n kube-system
```

### 2. 下载和配置

```bash
# 克隆或下载Helm chart
cd middleware-helm

# 查看默认配置
cat values.yaml

# 根据需要编辑custom-values.yaml
vim custom-values.yaml
```

### 3. 安装

#### 方式1：使用脚本安装（推荐）

**Linux/Mac:**
```bash
bash install.sh default middleware
```

**Windows PowerShell:**
```powershell
.\install.ps1 -Namespace default -ReleaseName middleware
```

#### 方式2：手动安装

```bash
# 创建namespace
kubectl create namespace default

# 安装Helm chart
helm install middleware ./middleware-helm -n default

# 使用自定义配置安装
helm install middleware ./middleware-helm -n default -f custom-values.yaml
```

### 4. 验证部署

```bash
# 等待所有Pod就绪（2-3分钟）
kubectl wait --for=condition=ready pod -l app=mysql -n default --timeout=300s
kubectl wait --for=condition=ready pod -l app=nacos -n default --timeout=300s
kubectl wait --for=condition=ready pod -l app=redis -n default --timeout=300s
kubectl wait --for=condition=ready pod -l app=rabbitmq -n default --timeout=300s
kubectl wait --for=condition=ready pod -l app=seata -n default --timeout=300s

# 运行验证脚本
bash verify.sh default
```

## 部署架构

```
┌─────────────────────────────────────────────────────────┐
│                   Kubernetes Cluster                     │
├─────────────────────────────────────────────────────────┤
│                                                           │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐   │
│  │    MySQL     │  │    Nacos     │  │    Seata     │   │
│  │   (Port      │  │   (Port      │  │   (Port      │   │
│  │   3306)      │  │   8848)      │  │   8091)      │   │
│  └──────────────┘  └──────────────┘  └──────────────┘   │
│         ↓                                       ↑          │
│    [PVC-10Gi]                                  │          │
│  (managed-nfs)                          [init container]  │
│                                                           │
│  ┌──────────────┐  ┌──────────────┐                      │
│  │  RabbitMQ    │  │    Redis     │                      │
│  │   (Port      │  │   (Port      │                      │
│  │  5672)       │  │   6379)      │                      │
│  └──────────────┘  └──────────────┘                      │
│                          ↓                                │
│                    [PVC-2Gi]                             │
│                  (managed-nfs)                           │
│                                                           │
│  ┌──────────────────────────────────────────────────┐   │
│  │  Ingress (ingress-nginx)                         │   │
│  │  - nacos.local → nacos:8848                      │   │
│  │  - mysql.local → mysql:3306                      │   │
│  └──────────────────────────────────────────────────┘   │
│                          ↓                                │
│              [MetalLB LoadBalancer]                      │
│                                                           │
└─────────────────────────────────────────────────────────┘
```

## 配置最佳实践

### 1. 生产环境配置

对于生产环境，建议修改以下配置：

```yaml
# production-values.yaml
mysql:
  replicaCount: 1
  resources:
    requests:
      cpu: 500m
      memory: 1Gi
    limits:
      cpu: 1000m
      memory: 2Gi
  persistence:
    size: 50Gi  # 增加存储

nacos:
  replicaCount: 3  # 提高高可用
  resources:
    requests:
      cpu: 200m
      memory: 512Mi
    limits:
      cpu: 1000m
      memory: 1Gi

seata:
  replicaCount: 2
  resources:
    requests:
      cpu: 200m
      memory: 512Mi
    limits:
      cpu: 1000m
      memory: 1Gi

redis:
  persistence:
    size: 10Gi  # 增加存储

rabbitmq:
  resources:
    requests:
      cpu: 200m
      memory: 512Mi
    limits:
      cpu: 1000m
      memory: 1Gi
```

部署：
```bash
helm install middleware ./middleware-helm -n production -f production-values.yaml
```

### 2. 开发环境配置

对于开发环境，使用默认值即可，所有服务都配置最小资源。

### 3. 高可用配置

```yaml
# ha-values.yaml
mysql:
  replicaCount: 1  # MySQL单节点，使用PVC保证数据安全

nacos:
  replicaCount: 3  # Nacos集群模式
  
seata:
  replicaCount: 2  # Seata多副本

redis:
  replicaCount: 1  # Redis单节点
  
rabbitmq:
  replicaCount: 1  # RabbitMQ单节点
```

## 升级和回滚

### 升级版本

```bash
# 升级到最新版本
helm upgrade middleware ./middleware-helm -n default

# 升级并设置新值
helm upgrade middleware ./middleware-helm -n default \
  --set mysql.persistence.size=20Gi \
  --set nacos.replicaCount=3

# 查看升级历史
helm history middleware -n default
```

### 升级单个中间件

修改values.yaml中对应的镜像tag，例如升级Nacos：

```yaml
nacos:
  image:
    tag: "v2.3.0"  # 改为新版本
```

然后执行：
```bash
helm upgrade middleware ./middleware-helm -n default -f values.yaml
```

### 回滚

```bash
# 查看版本历史
helm history middleware -n default

# 回滚到上一个版本
helm rollback middleware -n default

# 回滚到特定版本
helm rollback middleware 1 -n default
```

## 监控和告警

### 监控Pod资源使用

```bash
# 实时监控
kubectl top pods -n default

# 监控Node资源
kubectl top nodes

# 持续监控
watch -n 2 'kubectl top pods -n default'
```

### 配置资源告警

建议使用Prometheus + Alertmanager进行监控：

```bash
# 安装Prometheus Operator
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm install prometheus prometheus-community/kube-prometheus-stack -n monitoring --create-namespace
```

## 备份和恢复

### 备份MySQL数据

```bash
# 备份所有数据库
kubectl exec deployment/mysql -n default -- \
  mysqldump -u root -p'root123456' --all-databases > /backup/mysql-full.sql

# 备份特定数据库
kubectl exec deployment/mysql -n default -- \
  mysqldump -u root -p'root123456' nacos_config > /backup/nacos-config.sql

kubectl exec deployment/mysql -n default -- \
  mysqldump -u root -p'root123456' seata > /backup/seata.sql
```

### 恢复MySQL数据

```bash
# 恢复所有数据库
kubectl exec -i deployment/mysql -n default -- \
  mysql -u root -p'root123456' < /backup/mysql-full.sql
```

### 备份Redis数据

```bash
# 触发Redis快照
kubectl exec deployment/redis -n default -- redis-cli BGSAVE

# 复制RDB文件
kubectl cp default/redis-xxx:/data/dump.rdb ./redis-backup.rdb
```

### 备份PVC数据

```bash
# 通过NFS直接备份
cp -r /mnt/nfs-storage/pvc-xxx /backup/mysql-pvc-backup
cp -r /mnt/nfs-storage/pvc-xxx /backup/redis-pvc-backup
```

## 故障排查指南

### 1. Pod无法启动

**症状**: Pod状态为Pending或CrashLoopBackOff

**排查步骤**:
```bash
# 查看Pod事件
kubectl describe pod <pod-name> -n default

# 查看Pod日志
kubectl logs <pod-name> -n default
kubectl logs <pod-name> -n default --previous  # 前一个容器日志

# 检查资源配额
kubectl describe resourcequota -n default
```

### 2. PVC无法绑定

**症状**: PVC状态为Pending

**排查步骤**:
```bash
# 检查PVC状态和事件
kubectl describe pvc <pvc-name> -n default

# 检查StorageClass
kubectl get sc
kubectl describe sc managed-nfs-storage

# 检查PV
kubectl get pv
```

### 3. 服务连接失败

**症状**: Pod无法连接到其他服务

**排查步骤**:
```bash
# 进入Pod进行网络测试
kubectl exec -it <pod-name> -n default -- bash

# 在Pod内测试DNS
nslookup mysql
nslookup nacos

# 测试连接
nc -zv mysql 3306
telnet nacos 8848
```

### 4. 性能问题

**症状**: 服务响应缓慢，CPU/内存占用高

**排查步骤**:
```bash
# 查看资源使用
kubectl top pods -n default
kubectl top nodes

# 查看是否有Pod被限制
kubectl describe pod <pod-name> -n default | grep -A 5 "Limits"

# 调整资源限制
helm upgrade middleware ./middleware-helm -n default \
  --set mysql.resources.limits.cpu=2000m \
  --set mysql.resources.limits.memory=4Gi
```

## 安全加固

### 1. 修改默认密码

```bash
# 生成新密码
NEW_PASS=$(openssl rand -base64 32)

# 更新MySQL密码
helm upgrade middleware ./middleware-helm -n default \
  --set mysql.auth.rootPassword=$NEW_PASS \
  --set mysql.auth.password=$NEW_PASS \
  --set mysql.auth.seataPassword=$NEW_PASS

# 更新RabbitMQ密码
helm upgrade middleware ./middleware-helm -n default \
  --set rabbitmq.auth.password=$NEW_PASS
```

### 2. 启用Nacos认证

```yaml
nacos:
  # ... 其他配置
  env:
    NACOS_AUTH_ENABLE: "true"
    NACOS_AUTH_TOKEN: "your-secret-token"
```

### 3. 配置NetworkPolicy

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: middleware-network-policy
  namespace: default
spec:
  podSelector: {}
  policyTypes:
  - Ingress
  - Egress
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          name: default
  egress:
  - to:
    - namespaceSelector:
        matchLabels:
          name: default
```

## 常见问题解决

### Q: Nacos启动缓慢或无法连接MySQL

A: 确保MySQL已完全启动。检查logs：
```bash
kubectl logs deployment/nacos -n default --tail=50
```

等待initContainer初始化完成。

### Q: 如何更新镜像版本

A: 编辑values.yaml中的image tag：
```yaml
nacos:
  image:
    tag: "v2.3.0"  # 改为新版本
```

然后执行：
```bash
helm upgrade middleware ./middleware-helm -n default
```

### Q: 如何扩展/缩小部署规模

A: 修改replicaCount：
```bash
helm upgrade middleware ./middleware-helm -n default \
  --set nacos.replicaCount=5 \
  --set seata.replicaCount=3
```

### Q: 如何完全删除部署并清理数据

A: 
```bash
# 卸载Helm release
helm uninstall middleware -n default

# 删除PVC（这会删除所有数据）
kubectl delete pvc --all -n default

# 删除namespace（可选）
kubectl delete namespace default
```

## 性能优化建议

1. **调整MySQL缓冲池**: 根据可用内存修改innodb_buffer_pool_size
2. **优化Redis持久化**: 根据数据量调整RDB保存策略
3. **调整RabbitMQ内存**: 修改vm_memory_high_watermark设置
4. **增加Nacos副本**: 在高并发场景使用3-5个副本
5. **使用NodeAffinity**: 将数据库服务固定到高性能节点

## 支持和反馈

遇到问题？
1. 查看[COMMANDS.md](COMMANDS.md)中的快速命令
2. 查看[README.md](README.md)中的故障排查部分
3. 检查logs：`kubectl logs <pod-name> -n default`
4. 提交Issue或Pull Request
