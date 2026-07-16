# px-redis-spring-boot-starter 开发者指南

> **模块职责**：封装 Spring RedisTemplate（`RedisService`）和 Redisson（`RedisLockService`），提供统一的缓存操作与分布式锁能力，并自动为所有 Redis Key 添加应用名前缀，实现命名空间隔离。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-redis-spring-boot-starter</artifactId>
</dependency>
```

---

## 二、配置项（Nacos 中配置）

```yaml
spring:
  application:
    name: xxx-service   # 必须：用于生成 Redis Key 前缀 zdpx:{name}:
  data:
    redis:
      host: ${REDIS_IP}
      port: ${REDIS_PORT:6379}
      password: ${REDIS_PASSWORD}
      database: ${REDIS_DATABASE:0}
      timeout: 3000ms
```

> Redisson 与 `RedisService` 读取 Spring Boot 3 的 `spring.data.redis.*` 配置，**无需额外配置**。

---

## 三、Redis Key 前缀机制

框架自动为所有 Key 追加前缀 `zdpx:{applicationName}:`，业务代码中**无需手动添加**：

| 代码中的 Key | Redis 实际存储（应用名为 `my-service`） |
|-------------|--------------------------------------|
| `user:1001` | `zdpx:my-service:user:1001` |
| `lock:order:create:abc` | `zdpx:my-service:lock:order:create:abc` |

**跨应用访问**：Key 前加 `~` 前缀可忽略应用前缀：

```java
// 访问 px-auth 模块的 Token 缓存（跨应用）
redisService.getCacheObject("~zdpx:px-auth:auth-center:login-tokens:" + token);
```

---

## 四、RedisService 基础操作

包路径：`com.zdpx.pxframework.redis.service.RedisService`

```java
@Resource
private RedisService redisService;
```

### 4.1 基础对象操作

```java
// 写入缓存（永久）
redisService.setCacheObject("xxx:data:" + id, entity);

// 写入缓存（带过期时间）
redisService.setCacheObject("xxx:data:" + id, entity, 3600L, TimeUnit.SECONDS);

// 读取缓存
XxxEntity cached = redisService.getCacheObject("xxx:data:" + id);

// 删除缓存
redisService.deleteObject("xxx:data:" + id);

// 判断是否存在
Boolean exists = redisService.hasKey("xxx:data:" + id);

// 设置/刷新过期时间（秒）
redisService.expire("xxx:data:" + id, 3600L);
```

### 4.2 原子操作

```java
// 原子自增（计数器）
Long count = redisService.increment("xxx:counter:" + bizId);
Long count = redisService.incrementBy("xxx:counter:" + bizId, 5L);

// 原子自减
Long count = redisService.decrement("xxx:counter:" + bizId);

// 原子获取并删除（防重提交令牌）
String token = redisService.getAndDelete("xxx:submit-token:" + userId);
```

### 4.3 集合操作

```java
// List
redisService.setCacheList("xxx:list:" + groupId, dataList);
List<XxxEntity> list = redisService.getCacheList("xxx:list:" + groupId);
redisService.pushCacheList("xxx:list:" + groupId, newItem);  // 追加到列表

// Set
redisService.setCacheSet("xxx:set:" + groupId, dataSet);
Set<XxxEntity> set = redisService.getCacheSet("xxx:set:" + groupId);

// Map（Hash）
redisService.setCacheMap("xxx:map:" + groupId, dataMap);
Map<String, XxxEntity> map = redisService.getCacheMap("xxx:map:" + groupId);
redisService.setCacheMapValue("xxx:map:" + groupId, fieldKey, value);
XxxEntity val = redisService.getCacheMapValue("xxx:map:" + groupId, fieldKey);
```

### 4.4 消息发布

```java
// 向频道发布消息
redisService.publish("xxx:channel:notify", message);
redisService.publishJson("xxx:channel:notify", objectMessage);
```

> 当前 `publish()` 与 `publishJson()` 都直接调用 `RedisTemplate.convertAndSend()`；`publishJson()` 没有显式执行 JSON 转换，最终消息格式由 RedisTemplate 的序列化器决定，不要仅凭方法名假设收到的一定是 JSON 字符串。

### 4.5 版本与扫描语义

- `getAndDelete()` / `getCacheObjectAndDelete()` 使用 Redis `GETDEL` 语义，运行环境需要 Redis 6.2+
- `keys(pattern)` 当前实现使用 `SCAN` 分批遍历，不调用阻塞式 `KEYS`
- `executeWithLock()` 会保留 `GlobalException`，其他业务异常会包装为框架锁执行失败错误码

---

## 五、RedisLockService 分布式锁

包路径：`com.zdpx.pxframework.redis.service.RedisLockService`，底层基于 Redisson。

```java
@Resource
private RedisLockService redisLockService;
```

### 5.1 自动模式（推荐）

```java
// 无返回值（默认等待30秒，持有60秒）
redisLockService.executeWithLock("lock:xxx:op:" + id, () -> {
    // 业务逻辑，锁自动释放
});

// 有返回值
XxxEntity result = redisLockService.executeWithLock("lock:xxx:load:" + id, () -> {
    return getById(id);
});

// 自定义超时（waitTime=5秒等待，leaseTime=30秒持有）
redisLockService.executeWithLock("lock:xxx:op:" + id, 5, 30, () -> {
    // 快速操作
});
```

### 5.2 手动模式（不推荐，需严格手动释放）

```java
String lockKey = "lock:xxx:op:" + id;
boolean locked = redisLockService.tryLock(lockKey, 30);
if (!locked) {
    throw new GlobalException(CodeMsg.LOCK_ACQUIRE_TIMEOUT);
}
try {
    // 业务逻辑
} finally {
    redisLockService.unlock(lockKey);  // 仅在成功持锁后释放
}
```

---

## 六、Key 命名规范

| 类型 | 格式 | 示例 |
|------|------|------|
| 普通缓存 | `{模块}:{资源}:{id}` | `user:info:1001` |
| 列表缓存 | `{模块}:{资源}:list:{条件}` | `dept:children:list:10` |
| 分布式锁 | `lock:{模块}:{操作}[:{id}]` | `lock:order:create:abc123` |
| 防重令牌 | `{模块}:submit-token:{userId}` | `order:submit-token:1001` |

---

## 七、常见使用场景

### 场景 1：查询结果缓存 + 修改时清除

```java
public XxxEntity getById(String id) {
    String key = "xxx:info:" + id;
    XxxEntity cached = redisService.getCacheObject(key);
    if (cached != null) {
        return cached;
    }
    XxxEntity entity = baseMapper.selectById(id);
    if (entity != null) {
        redisService.setCacheObject(key, entity, 3600L, TimeUnit.SECONDS);
    }
    return entity;
}

@Transactional(rollbackFor = Exception.class)
public void updateXxx(XxxEntity entity) {
    super.updateById(entity);
    redisService.deleteObject("xxx:info:" + entity.getId());  // 删除缓存
}
```

### 场景 2：防止重复提交（令牌机制）

```java
public void submit(String userId, XxxForm form) {
    String tokenKey = "xxx:submit-token:" + userId;
    // 原子获取并删除，确保 token 只能消费一次
    String token = redisService.getAndDelete(tokenKey);
    if (token == null) {
        throw new GlobalException(XxxCodeMsg.SUBMIT_REPEAT);
    }
    // 业务逻辑
}
```

### 场景 3：分布式锁防止并发

```java
public void processOrder(String orderId) {
    String lockKey = "lock:order:process:" + orderId;
    redisLockService.executeWithLock(lockKey, () -> {
        // 保证同一订单不会被并发处理
        XxxEntity order = getById(orderId);
        if (order.getStatus() != OrderStatus.PENDING) {
            throw new GlobalException(XxxCodeMsg.ORDER_NOT_PENDING);
        }
        // 处理逻辑
    });
}
```

---

## 八、注意事项

- **Key 命名使用小写 + 冒号**：规范命名，方便 Redis 管理工具中按命名空间查看
- **不要手动加应用前缀**：框架自动添加，手动加会导致 Key 重复叠加
- **优先使用自动模式锁**：避免手动模式忘记释放锁导致死锁
- **缓存穿透防护**：查询结果为空时，可存入短过期时间的空值防止穿透
- **集合操作注意大 Key**：避免将超大 List/Set/Map 存入单个 Redis Key
