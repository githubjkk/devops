# 微服务中间件Helm部署指南

## 概述
本Helm chart用于在Kubernetes环境中部署完整的微服务中间件栈，包括：
- **MySQL 8.0** - 数据库服务（为Nacos和Seata提供存储）
- **Nacos v2.2.0** - 服务注册与配置中心
- **Seata 1.7.0** - 分布式事务协调器
- **RabbitMQ 3.12** - 消息队列（支持延时队列）
- **Redis 7.0** - 缓存服务

## 前置条件
K8S集群需要满足以下条件：
1. 已安装 `managed-nfs-storage` StorageClass
2. 已安装并启用 `ingress-nginx` Ingress Controller
3. 已安装 `metallb` (可选，用于LoadBalancer Service)

## 快速开始

### 1. 安装Helm chart
```bash
# 从工作目录安装
helm install middleware ./middleware-helm -n default

# 或使用自定义values文件
helm install middleware ./middleware-helm -n default -f custom-values.yaml

# 升级已有的部署
helm upgrade middleware ./middleware-helm -n default

# 卸载部署
helm uninstall middleware -n default
```

### 2. 检查部署状态
```bash
# 查看所有Pod
kubectl get pods -n default | grep -E 'mysql|nacos|seata|rabbitmq|redis'

# 查看Deployment状态
kubectl get deployments -n default | grep -E 'mysql|nacos|seata|rabbitmq|redis'

# 查看Services
kubectl get svc -n default | grep -E 'mysql|nacos|seata|rabbitmq|redis'

# 查看Ingress
kubectl get ingress -n default
```

### 3. 验证服务连通性
```bash
# 检查MySQL连接
kubectl exec -it deployment/mysql -n default -- mysql -u root -p'root123456' -e "SHOW DATABASES;"

# 检查Nacos是否运行
kubectl logs -f deployment/nacos -n default

# 检查其他服务日志
kubectl logs -f deployment/seata -n default
kubectl logs -f deployment/rabbitmq -n default
kubectl logs -f deployment/redis -n default
```

## 服务访问

### 内部访问（Pod内部）
```
MySQL:     mysql:3306
Nacos:     nacos:8848
Seata:     seata:8091
RabbitMQ:  rabbitmq:5672 (AMQP), rabbitmq:15672 (Management)
Redis:     redis:6379
```

### Ingress访问
- **Nacos**: http://nacos.local/
- **MySQL**: mysql.local (注意：MySQL不适合通过HTTP访问，建议通过Pod内Service)

若要通过本地访问，需要修改hosts文件或配置DNS：
```bash
# Linux/Mac
echo "127.0.0.1 nacos.local mysql.local" >> /etc/hosts

# Windows
添加到 C:\Windows\System32\drivers\etc\hosts
```

## 配置说明

### values.yaml 主要配置项

#### MySQL配置
```yaml
mysql:
  enabled: true
  persistence:
    size: 10Gi                    # 数据卷大小
  auth:
    rootPassword: "root123456"    # root用户密码
    user: nacos                   # Nacos用户名
    password: "nacos123456"       # Nacos用户密码
    seataUser: seata              # Seata用户名
    seataPassword: "seata123456"  # Seata用户密码
```

#### Nacos配置
```yaml
nacos:
  enabled: true
  mode: standalone                # 单节点模式
  mysql:
    url: "jdbc:mysql://..."       # MySQL连接字符串
  ingress:
    enabled: true
    hosts:
      - host: nacos.local
```

#### Seata配置
```yaml
seata:
  enabled: true
  mysql:
    host: mysql                   # MySQL主机
    database: seata               # Seata数据库
```

#### RabbitMQ配置
```yaml
rabbitmq:
  enabled: true
  auth:
    username: guest
    password: "guest"
```

#### Redis配置
```yaml
redis:
  enabled: true
  persistence:
    size: 2Gi                     # 数据卷大小
```

### 修改配置

若需修改配置，创建自定义values文件：
```yaml
# custom-values.yaml
mysql:
  persistence:
    size: 20Gi
  auth:
    rootPassword: "your-password"

nacos:
  ingress:
    hosts:
      - host: nacos.example.com
```

然后使用：
```bash
helm install middleware ./middleware-helm -n default -f custom-values.yaml
```

## 资源占用

本Helm chart遵循最小化资源占用原则：

| 服务 | CPU请求 | 内存请求 | CPU限制 | 内存限制 |
|-----|--------|--------|--------|--------|
| MySQL | 100m | 256Mi | 500m | 512Mi |
| Nacos | 100m | 256Mi | 500m | 512Mi |
| Seata | 100m | 256Mi | 500m | 512Mi |
| RabbitMQ | 100m | 256Mi | 500m | 512Mi |
| Redis | 50m | 128Mi | 200m | 256Mi |

总计：~550m CPU, ~1.3Gi 内存（请求）

## 数据持久化

### MySQL
- 使用 `managed-nfs-storage` StorageClass
- 数据存储于 `/var/lib/mysql`
- PVC大小：10Gi（可通过values.yaml修改）

### Redis
- 使用 `managed-nfs-storage` StorageClass
- 数据存储于 `/data`
- PVC大小：2Gi（可通过values.yaml修改）

## 数据库初始化

### Nacos数据库
在首次部署时，initContainer会自动初始化Nacos所需的数据库表：
- 创建 `nacos_config` 数据库
- 创建所有必需的Nacos表
- 创建Nacos用户

### Seata数据库
在首次部署时，initContainer会自动初始化Seata所需的数据库表：
- 创建 `seata` 数据库
- 创建 `global_table`、`branch_table`、`lock_table` 等表
- 创建Seata用户

## 故障排查

### 1. Nacos无法启动
```bash
# 查看日志
kubectl logs deployment/nacos -n default --tail=100

# 检查MySQL连接
kubectl exec -it deployment/nacos -n default -- bash
# 在Pod内执行
mysql -h mysql -u nacos -p'nacos123456' -e "SHOW DATABASES;"
```

### 2. Seata无法启动
```bash
# 检查Seata日志
kubectl logs deployment/seata -n default --tail=100

# 验证MySQL数据库是否创建
kubectl exec -it deployment/mysql -n default -- mysql -u root -p'root123456' -e "USE seata; SHOW TABLES;"
```

### 3. PVC无法绑定
```bash
# 检查PVC状态
kubectl get pvc -n default

# 检查StorageClass
kubectl get sc

# 查看PVC事件
kubectl describe pvc mysql-pvc -n default
kubectl describe pvc redis-pvc -n default
```

### 4. 清理和重新部署
```bash
# 卸载部署
helm uninstall middleware -n default

# 删除PVC（谨慎操作，会删除数据）
kubectl delete pvc mysql-pvc redis-pvc -n default

# 重新安装
helm install middleware ./middleware-helm -n default
```

## 环境变量和参数

### MySQL环境变量
- `MYSQL_ROOT_PASSWORD` - root用户密码
- `MYSQL_DATABASE` - 默认数据库
- `MYSQL_USER` - 普通用户
- `MYSQL_PASSWORD` - 普通用户密码

### Nacos环境变量
- `MODE` - 运行模式（standalone/cluster）
- `SPRING_DATASOURCE_PLATFORM` - 数据源平台（mysql）
- `MYSQL_SERVICE_HOST` - MySQL主机
- `MYSQL_SERVICE_PORT` - MySQL端口
- `NACOS_AUTH_ENABLE` - 是否启用认证

### Seata环境变量
- `STORE_MODE` - 存储模式（db/file）
- `SEATA_IP` - Seata绑定IP
- `SEATA_PORT` - Seata端口

## 安全建议

1. **修改默认密码**
   - 修改MySQL root密码
   - 修改RabbitMQ guest密码
   - 在values.yaml中配置新密码

2. **启用认证**
   - 考虑为Nacos启用认证机制
   - 使用Kubernetes Secret存储敏感信息

3. **网络策略**
   - 建议配置NetworkPolicy限制流量
   - 仅允许必要的服务间通信

4. **监控和日志**
   - 配置日志聚合（ELK、Loki等）
   - 监控CPU、内存使用情况
   - 设置告警规则

## 升级指南

### 升级Helm chart版本
```bash
# 查看当前部署
helm list -n default

# 升级到新版本
helm upgrade middleware ./middleware-helm -n default

# 回滚到上一个版本
helm rollback middleware -n default
```

### 升级单个中间件版本
修改values.yaml中对应的镜像tag，然后执行：
```bash
helm upgrade middleware ./middleware-helm -n default -f values.yaml
```

## 卸载

```bash
# 卸载Helm release
helm uninstall middleware -n default

# 删除namespace（可选）
kubectl delete namespace default
```

## 常见问题

### Q: 如何查看Nacos服务？
A: 等待Nacos Pod启动完成后，可以访问 http://nacos.local/nacos 或通过内部DNS访问 nacos:8848

### Q: RabbitMQ支持延时队列吗？
A: 本部署的RabbitMQ通过消息TTL和死信队列实现延时功能，无需额外插件

### Q: 如何增加中间件的副本数？
A: 修改values.yaml中的 `replicaCount` 值，或使用：
```bash
helm upgrade middleware ./middleware-helm -n default --set nacos.replicaCount=3
```

### Q: Seata的配置文件在哪里？
A: Seata的配置通过ConfigMap注入，位于 `/seata-server/resources/application.yaml`

### Q: 如何备份数据？
A: 通过备份NFS存储中的持久化卷数据：
- MySQL数据：`/path/to/nfs/mysql-pvc`
- Redis数据：`/path/to/nfs/redis-pvc`

## 性能优化建议

1. **调整资源请求/限制** - 根据实际负载调整values.yaml
2. **优化MySQL配置** - 调整 `max_connections`、`innodb_buffer_pool_size` 等
3. **RabbitMQ性能** - 调整 `channel_max`、内存水位等
4. **Redis持久化** - 根据需要调整RDB保存策略

## 支持和反馈

如有问题或建议，请提交Issue或PR。

## License

MIT
