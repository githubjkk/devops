# 中间件配置详解

## 目录
1. [MySQL 配置](#mysql-配置)
2. [Nacos 配置](#nacos-配置)
3. [Seata 配置](#seata-配置)
4. [RabbitMQ 配置](#rabbitmq-配置)
5. [Redis 配置](#redis-配置)

---

## MySQL 配置

### 镜像信息
- **镜像**: `docker.m.daocloud.io/mysql:8.0`
- **版本**: 8.0（官方推荐用于生产环境）

### 关键配置

#### 存储配置
```yaml
mysql:
  persistence:
    enabled: true
    storageClassName: managed-nfs-storage  # 使用NFS存储确保数据持久化
    size: 10Gi                              # 初始大小，可根据需求调整
    mountPath: /var/lib/mysql               # 容器内数据目录
```

#### 认证配置
```yaml
mysql:
  auth:
    rootPassword: "root123456"      # Root用户密码
    database: nacos_config          # 默认创建的数据库
    user: nacos                     # Nacos用户名
    password: "nacos123456"         # Nacos用户密码
    seataUser: seata                # Seata用户名
    seataPassword: "seata123456"    # Seata用户密码
```

#### 资源限制
```yaml
mysql:
  resources:
    requests:
      cpu: 100m          # 最少保留资源
      memory: 256Mi
    limits:
      cpu: 500m          # 最多可用资源
      memory: 512Mi
```

**性能调优建议**：
- 生产环境可增加到 `cpu: 1000m, memory: 2Gi`
- 大数据量场景可增加到 `cpu: 2000m, memory: 4Gi`

#### 初始化数据库
MySQL启动时会自动执行以下操作：
1. 创建 `nacos_config` 数据库
2. 创建 `seata` 数据库
3. 创建Nacos用户并授予权限
4. 创建Seata用户并授予权限

#### 连接信息
- **主机**: `mysql` (Kubernetes DNS)
- **端口**: `3306`
- **连接字符串**: `mysql://mysql:3306`

### 常见配置修改

#### 增加存储空间
```bash
helm upgrade middleware ./middleware-helm \
  --set mysql.persistence.size=20Gi -n default
```

#### 修改默认密码
```bash
helm upgrade middleware ./middleware-helm \
  --set mysql.auth.rootPassword=newpassword \
  --set mysql.auth.password=newpassword \
  --set mysql.auth.seataPassword=newpassword \
  -n default
```

---

## Nacos 配置

### 镜像信息
- **镜像**: `docker.m.daocloud.io/nacos/nacos-server:v2.2.0`
- **版本**: v2.2.0（稳定版，建议生产环境使用）

### 部署模式
```yaml
nacos:
  mode: standalone  # 单节点模式，适合中小型部署
```

**可选模式**:
- `standalone`: 单节点（推荐本部署使用）
- `cluster`: 集群模式（需多个副本）

### 数据源配置
```yaml
nacos:
  mysql:
    url: "jdbc:mysql://mysql:3306/nacos_config?characterEncoding=utf8&connectTimeout=1000&socketTimeout=3000&autoReconnect=true&useUnicode=true&useSSL=false&serverTimezone=UTC"
    user: nacos
    password: "nacos123456"
```

**配置说明**:
- `characterEncoding=utf8`: UTF-8编码支持中文
- `connectTimeout=1000`: 连接超时1秒
- `socketTimeout=3000`: 数据读取超时3秒
- `autoReconnect=true`: 连接断开自动重连
- `serverTimezone=UTC`: 时区设置

### 关键环境变量

```yaml
env:
  MODE: standalone                           # 运行模式
  SPRING_DATASOURCE_PLATFORM: mysql          # 数据源类型
  MYSQL_SERVICE_HOST: mysql                  # MySQL服务主机
  MYSQL_SERVICE_PORT: "3306"                 # MySQL服务端口
  MYSQL_SERVICE_DB_NAME: nacos_config        # 数据库名
  MYSQL_SERVICE_USER: nacos                  # 用户名
  MYSQL_SERVICE_PASSWORD: "nacos123456"      # 用户密码
  NACOS_AUTH_ENABLE: "false"                 # 是否启用认证
  NACOS_AUTH_TOKEN_EXPIRE_SECONDS: "18000"   # 认证令牌过期时间(秒)
  NACOS_CORE_AUTH_ENABLED: "false"           # 核心认证开关
```

### Ingress配置
```yaml
nacos:
  ingress:
    enabled: true
    className: nginx                         # 使用nginx ingress
    hosts:
      - host: nacos.local
        paths:
          - path: /
            pathType: Prefix
```

**访问地址**:
- 内部: `http://nacos:8848/nacos`
- Ingress: `http://nacos.local/nacos` (需要配置hosts)

### 初始化数据

首次部署时，Nacos initContainer会：
1. 等待MySQL启动
2. 执行MySQL Schema SQL脚本
3. 创建所需的数据表（config_info、config_tags等）

**默认用户**:
- 用户名: `nacos`
- 密码: 由Helm chart根据schema.sql设置

### 资源配置
```yaml
nacos:
  resources:
    requests:
      cpu: 100m          # 最少100m CPU
      memory: 256Mi      # 最少256Mi内存
    limits:
      cpu: 500m          # 最多500m CPU
      memory: 512Mi      # 最多512Mi内存
```

**调优建议**:
- 低并发: 保持默认配置
- 中并发: `cpu: 500m, memory: 512Mi`
- 高并发: `cpu: 1000m, memory: 1Gi` (并增加副本数)

### 常见配置修改

#### 启用认证
```yaml
# 修改values.yaml
nacos:
  env:
    NACOS_AUTH_ENABLE: "true"
    NACOS_AUTH_TOKEN: "your-secret-key-min-32-characters!!!"
```

#### 增加副本数（高可用）
```bash
helm upgrade middleware ./middleware-helm \
  --set nacos.replicaCount=3 -n default
```

#### 修改Ingress host
```bash
helm upgrade middleware ./middleware-helm \
  --set nacos.ingress.hosts[0].host=nacos.example.com -n default
```

### 健康检查
```bash
# 检查Nacos健康状态
curl http://nacos:8848/nacos/v1/console/health/readiness

# Pod内检查
kubectl exec -it deployment/nacos -- \
  curl http://localhost:8848/nacos/v1/console/health/readiness
```

---

## Seata 配置

### 镜像信息
- **镜像**: `harbor.stardance/library/seata-server:1.7.0`
- **版本**: 1.7.0（稳定版）

### 部署模式
```yaml
seata:
  mode: standalone  # 单节点模式
```

### 数据源配置
```yaml
seata:
  mysql:
    host: mysql                          # MySQL主机
    port: 3306                           # MySQL端口
    user: seata                          # Seata数据库用户
    password: "seata123456"              # Seata数据库密码
    database: seata                      # Seata数据库名
```

### Seata配置说明

Seata配置通过ConfigMap注入，位置为 `/seata-server/resources/application.yaml`

**关键配置项**:

```yaml
seata:
  config:
    type: db                          # 配置中心类型（db）
  registry:
    type: db                          # 注册中心类型（db）
  store:
    mode: db                          # 存储模式（数据库）
    db:
      datasource: druid              # 数据源（druid连接池）
      db-type: mysql                 # 数据库类型
      driver-class-name: com.mysql.cj.jdbc.Driver
      url: jdbc:mysql://...
      user: seata
      password: "seata123456"
  server:
    service-port: 8091               # Seata服务端口
    max-conn-count: 100              # 最大连接数
```

### 初始化表

首次部署时，Seata initContainer会创建三个关键表：

1. **global_table**: 全局事务表
   - 存储全局事务信息
   - 字段: xid, transaction_id, status, timeout等

2. **branch_table**: 分支事务表
   - 存储各个分支事务信息
   - 字段: branch_id, xid, resource_id, status等

3. **lock_table**: 行锁表
   - 存储分布式锁信息
   - 防止并发更新冲突

### 端口说明
- **8091**: HTTP服务端口（配置、管理API）
- **7091**: RPC通信端口（与客户端通信）

### 资源配置
```yaml
seata:
  resources:
    requests:
      cpu: 100m
      memory: 256Mi
    limits:
      cpu: 500m
      memory: 512Mi
```

### 健康检查
```bash
# 检查Seata连接
kubectl exec -it deployment/seata -- \
  nc -zv localhost 8091
```

### 常见配置修改

#### 修改最大连接数
```yaml
# 在ConfigMap中修改
seata:
  server:
    max-conn-count: 200  # 增加到200
```

#### 启用Seata监控
```bash
# 在Seata Pod内检查管理端口
kubectl port-forward service/seata 8091:8091
curl http://localhost:8091/api/config
```

---

## RabbitMQ 配置

### 镜像信息
- **镜像**: `docker.m.daocloud.io/rabbitmq:3.12-management-alpine`
- **版本**: 3.12（包含管理插件）
- **基础**: Alpine Linux（轻量级）

### 端口说明
```yaml
rabbitmq:
  service:
    ports:
      amqp: 5672         # AMQP协议端口（消息发送/接收）
      management: 15672  # 管理界面端口
```

### 认证配置
```yaml
rabbitmq:
  auth:
    username: guest            # 默认用户
    password: "guest"          # 默认密码
    erlangCookie: "mycookie"   # Erlang cookie（集群用）
```

### 性能配置

#### 内存管理
```yaml
# rabbitmq.conf
vm_memory_high_watermark.relative = 0.6  # 内存水位：60%
```

**说明**:
- 当内存使用达到60%时，RabbitMQ停止接收新消息
- 这是防止OOM的保护机制

#### 连接和通道限制
```yaml
# rabbitmq.conf
channel_max = 2048     # 最大通道数
heartbeat = 30         # 心跳间隔（秒）
listeners.tcp.default = 5672  # 监听端口
```

### 队列配置

#### 延时队列实现

虽然RabbitMQ 3.12不包含官方延时插件，但可以通过以下方式实现延时：

1. **消息TTL + 死信队列** (推荐)
   ```
   业务队列 → (设置TTL) → 超期消息 → 死信交换机 → 延时队列 → 消费
   ```

2. **应用层实现**
   - 应用记录消息发送时间
   - 定时检查并处理过期消息

#### 配置管理UI (definitions.json)
```json
{
  "users": [
    {
      "name": "guest",
      "password": "guest",
      "tags": "administrator"
    }
  ],
  "vhosts": [
    { "name": "/" }
  ],
  "permissions": [
    {
      "user": "guest",
      "vhost": "/",
      "configure": ".*",
      "write": ".*",
      "read": ".*"
    }
  ]
}
```

### 资源配置
```yaml
rabbitmq:
  resources:
    requests:
      cpu: 100m
      memory: 256Mi
    limits:
      cpu: 500m
      memory: 512Mi
```

### 访问管理UI
```bash
# 本地端口转发
kubectl port-forward service/rabbitmq 15672:15672

# 浏览器访问
http://localhost:15672

# 登录凭证
用户名: guest
密码: guest
```

### 常见配置修改

#### 修改默认密码
```bash
helm upgrade middleware ./middleware-helm \
  --set rabbitmq.auth.password=newpassword -n default
```

#### 增加内存限制
```bash
# 修改values.yaml中的资源限制
rabbitmq:
  resources:
    limits:
      memory: 1Gi
```

#### 创建额外用户
```bash
# 进入RabbitMQ Pod
kubectl exec -it deployment/rabbitmq -- bash

# 添加用户
rabbitmqctl add_user username password
rabbitmqctl set_permissions -p / username ".*" ".*" ".*"
```

---

## Redis 配置

### 镜像信息
- **镜像**: `docker.m.daocloud.io/redis:7.0-alpine`
- **版本**: 7.0（最新稳定版）
- **基础**: Alpine Linux（轻量级）

### 存储配置
```yaml
redis:
  persistence:
    enabled: true
    storageClassName: managed-nfs-storage
    size: 2Gi                          # 初始大小
    mountPath: /data                   # 数据目录
```

### Redis配置说明

配置通过ConfigMap注入，位置为 `/usr/local/etc/redis/redis.conf`

**关键配置项**:

```yaml
# 网络配置
port 6379              # 监听端口
bind 0.0.0.0           # 绑定所有网卡
timeout 0              # 客户端空闲超时（0=永不超时）

# 内存管理
maxmemory 128mb        # 最大内存限制
maxmemory-policy allkeys-lru  # 内存淘汰策略

# 持久化 - RDB方式
save 900 1             # 900秒内改动1个Key则保存
save 300 10            # 300秒内改动10个Key则保存
save 60 10000          # 60秒内改动10000个Key则保存

dbfilename dump.rdb    # 数据库文件名
dir /data              # 数据存储目录

# 其他
requirepass ""         # 无密码（如需密码修改此项）
maxclients 10000       # 最大连接数
appendonly no          # AOF持久化关闭（RDB优先）
```

### 内存淘汰策略

```yaml
maxmemory-policy allkeys-lru
```

**可选策略**:
- `allkeys-lru`: 移除最近最少使用的任意Key
- `volatile-lru`: 移除设置过期时间的最近最少使用Key
- `allkeys-random`: 随机移除任意Key
- `volatile-random`: 随机移除设置过期时间的Key
- `noeviction`: 不驱逐，返回错误

### 持久化策略

**RDB (快照方式)** - 本部署使用:
- 优点: 文件小，加载快，适合备份
- 缺点: 可能丢失数据

**AOF (追加日志)** - 本部署禁用:
- 优点: 数据丢失少
- 缺点: 文件大，性能影响

### 资源配置
```yaml
redis:
  resources:
    requests:
      cpu: 50m          # 最低资源
      memory: 128Mi
    limits:
      cpu: 200m
      memory: 256Mi
```

### 健康检查
```bash
# 本地连接测试
kubectl exec -it deployment/redis -- redis-cli ping

# 查看Redis信息
kubectl exec -it deployment/redis -- redis-cli info
```

### 端口转发和访问
```bash
# 本地连接Redis
kubectl port-forward service/redis 6379:6379

# 使用redis-cli连接
redis-cli -h 127.0.0.1 -p 6379

# 常用命令
redis-cli PING           # 测试连接
redis-cli DBSIZE         # 查看键数量
redis-cli KEYS "*"       # 列出所有键
redis-cli FLUSHDB        # 清除当前数据库
redis-cli BGSAVE         # 后台保存快照
```

### 常见配置修改

#### 设置密码
```yaml
# 修改redis.conf
requirepass "your-password-here"
```

然后重启：
```bash
kubectl rollout restart deployment/redis -n default
```

#### 增加内存限制
```bash
helm upgrade middleware ./middleware-helm \
  --set redis.persistence.size=10Gi -n default
```

#### 修改淘汰策略
```yaml
maxmemory-policy volatile-lru  # 只淘汰带过期时间的键
```

#### 启用AOF持久化
```yaml
appendonly yes
appendfsync everysec  # 每秒同步一次
```

---

## 跨中间件配置关键点

### 1. 数据库初始化顺序
```
MySQL启动 → Nacos/Seata initContainer → 创建数据库和表 → Nacos/Seata应用启动
```

### 2. 服务依赖关系
```
Nacos ← MySQL
Seata ← MySQL
RabbitMQ (独立)
Redis (独立)
```

### 3. 网络通信
- 所有服务都使用Kubernetes DNS内部通信
- 例如: `mysql:3306`, `nacos:8848`, `redis:6379`

### 4. 存储持久化
- MySQL: 10Gi NFS存储
- Redis: 2Gi NFS存储
- 其他服务: 无持久化需求

### 5. 资源总占用 (生产建议)
```
总CPU请求: ~550m
总内存请求: ~1.3Gi
总存储: ~12Gi
```

---

## 故障排查配置检查

### 验证配置
```bash
# 查看helm配置
helm get values middleware -n default

# 查看渲染后的模板
helm get manifest middleware -n default | grep -A 20 "kind: ConfigMap"

# 进入容器查看配置
kubectl exec -it deployment/<service> -- cat /path/to/config
```

### 常见配置问题

1. **数据库连接超时**
   - 检查MySQL是否运行
   - 检查连接字符串中的主机名
   - 增加 `connectTimeout` 值

2. **内存溢出**
   - 检查 `maxmemory` 设置
   - 调整 `maxmemory-policy`
   - 增加Pod内存限制

3. **消息队列堵塞**
   - 检查RabbitMQ内存水位
   - 增加消费者
   - 调整 `channel_max`

---

更多信息，请参考：
- [README.md](README.md) - 总体使用指南
- [DEPLOYMENT_GUIDE.md](DEPLOYMENT_GUIDE.md) - 部署指南
- [COMMANDS.md](COMMANDS.md) - 快速命令参考
