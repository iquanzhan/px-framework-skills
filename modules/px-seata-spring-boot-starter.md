# px-seata-spring-boot-starter 开发者指南

> **模块职责**：集成 Seata AT 模式，通过 `@GlobalTransactional` 注解实现跨微服务的分布式事务，保证多个服务操作的原子性。单服务内只需使用 `@Transactional`，无需引入本模块。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-seata-spring-boot-starter</artifactId>
</dependency>
```

> **仅在需要跨服务事务时引入**。单服务内的多表操作使用 Spring 原生 `@Transactional` 即可。

---

## 二、配置项

### 2.1 框架内置配置（seata-default.yml）

`SeataAutoConfiguration` 通过 `@PropertySource` 加载模块内置的 `seata-default.yml`。当前源码中的关键默认值如下，文档不得把它们改写为尚不存在的 `${px.nacos.namespace}` 或 `${px.nacos.group}` 占位符：

```yaml
seata:
  enabled: true
  application-id: ${spring.application.name}
  enable-auto-data-source-proxy: true
  tx-service-group: default_tx_group
  data-source-proxy-mode: AT
  registry:
    type: nacos
    nacos:
      application: seata-server
      server-addr: ${px.nacos.ip}:${px.nacos.port}
      namespace: ""
      cluster: default
      group: SEATA_GROUP
  config:
    type: nacos
    nacos:
      server-addr: ${px.nacos.ip}:${px.nacos.port}
      namespace: ""
      group: SEATA_GROUP
      dataId: seataServer.properties
  service:
    vgroup-mapping:
      default_tx_group: default
```

> 源码配置还带有 Nacos 开发凭据默认值，生产部署必须通过外部安全配置覆盖。这里不复制实际默认值，避免形成可直接使用的弱凭据示例。

### 2.2 业务服务需要做的

**大多数场景下业务服务不需要额外配置 Seata**——只要：

1. 引入 `px-seata-spring-boot-starter` 依赖
2. 已正确配置 `px.nacos.*`（Nacos 地址）
3. 部署了与 `default_tx_group` / `SEATA_GROUP` 对应的 Seata Server

即可使用 `@GlobalTransactional`。当前内置 namespace 为空、group 为 `SEATA_GROUP`；若实际环境不同，业务服务必须显式覆盖并验证启动时最终生效值。由于 `@PropertySource` 与外部配置源的加载顺序会影响优先级，不能只凭同名键假设覆盖成功。

---

## 三、`@GlobalTransactional` 用法

加在**分布式事务的发起方**（Initiator）的 Service 方法上。参与方（被调用的其他服务）**不需要加**，由 Seata 自动协调回滚：

```java
import io.seata.spring.annotation.GlobalTransactional;

@Override
@GlobalTransactional(rollbackFor = Exception.class)
public void createOrderWithInventory(OrderForm form) {
    // 第一步：本地创建订单（本服务数据库操作）
    OrderEntity order = new OrderEntity();
    order.setUserId(form.getUserId());
    order.setAmount(form.getAmount());
    orderMapper.insert(order);

    // 第二步：调用库存服务扣减库存（跨服务操作，由 Seata 自动协调）
    Result<Boolean> result = remoteInventoryService.deduct(form.getItemId(), form.getQuantity());
    // Feign 拦截器自动转换异常，result 非成功时此处已抛出 GlobalException

    // 第三步：调用积分服务增加积分
    remotePointService.addPoints(form.getUserId(), calculatePoints(form.getAmount()));

    // 任意步骤抛出异常，Seata 自动回滚所有参与方的数据
}
```

---

## 四、`@Transactional` vs `@GlobalTransactional` 对比

| 维度 | `@Transactional` | `@GlobalTransactional` |
|------|-----------------|------------------------|
| 适用范围 | 单服务内（同一数据库） | 跨多个微服务 |
| 性能 | 高 | 较低（有 Seata 协调开销） |
| 依赖 | 无额外依赖 | 需要 Seata Server |
| 配置 | 无需配置 | 需配置 `seata.*` |
| 使用场景 | 90% 的业务场景 | 需要强一致性的跨服务操作 |

> **优先使用 `@Transactional`**，只有明确需要跨服务强一致性时才使用 `@GlobalTransactional`。

---

## 五、常见使用场景

### 场景 1：创建业务单据并同步更新其他服务数据

```java
@GlobalTransactional(rollbackFor = Exception.class)
public void createBiz(BizForm form) {
    // 1. 本服务写入数据
    BizEntity biz = convert(form);
    bizMapper.insert(biz);

    // 2. 通知系统服务更新统计数据（跨服务）
    remoteStatService.increment(form.getType(), SecurityConstant.INNER);

    // 3. 通知消息服务发送通知（跨服务）
    remoteNotifyService.send(biz.getId(), form.getUserId(), SecurityConstant.INNER);
}
```

### 场景 2：单服务多表操作（用 @Transactional，不用 @GlobalTransactional）

```java
// ✅ 单服务多表，用 @Transactional 即可
@Transactional(rollbackFor = Exception.class)
public void updateWithRelation(XxxForm form) {
    xxxMapper.updateById(buildEntity(form));
    xxxDetailMapper.deleteByXxxId(form.getId());
    xxxDetailMapper.insertBatch(buildDetails(form));
}
```

---

## 六、注意事项

- **`@GlobalTransactional` 加在发起方**：只有事务的第一个入口方法需要加，被调用的其他服务方法不要加
- **不能嵌套 `@Transactional`**：在 `@GlobalTransactional` 方法内部，本地 `@Transactional` 会被 Seata 接管，行为符合预期；但避免在同一方法上同时标注两个注解
- **参与方必须有 undo_log 表**：所有参与分布式事务的服务数据库中需要有 `undo_log` 表（Seata AT 模式要求）
- **幂等性设计**：网络异常可能导致 Seata 重试回滚，参与方接口需要做好幂等处理
- **避免长事务**：`@GlobalTransactional` 的事务时间越长，锁持有越久，性能影响越大，应尽量缩短事务范围
