# px-job-spring-boot-starter 开发者指南

> **模块职责**：基于 Quartz 提供定时任务调度能力，支持任务的动态增删改查、暂停/恢复、立即触发及失败重试。通过 `JobHandler` 接口解耦任务定义与调度配置。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-job-spring-boot-starter</artifactId>
</dependency>
```

---

## 二、实现 JobHandler

创建任务处理器，实现 `JobHandler` 接口并注册为 Spring Bean：

```java
import com.zdpx.pxframework.job.handler.JobHandler;
import org.springframework.stereotype.Component;

/**
 * xxx 同步任务
 *
 * @Description: 每5分钟同步一次 xxx 数据
 * @Author Cheng Xiaoxiao
 * @Date: 2025/xx/xx xx:xx
 */
@Component("xxxSyncJobHandler")   // Bean 名称即为任务处理器名称，调度时传入
public class XxxSyncJobHandler implements JobHandler {

    @Resource
    private XxxService xxxService;

    @Override
    public String execute(String param) throws Exception {
        // param 为调度时传入的参数（JSON 字符串或普通字符串）
        xxxService.syncData(param);
        return "同步完成";  // 返回值记录到日志
    }
}
```

> **Bean 名称即任务处理器名称**：`@Component("xxxSyncJobHandler")` 中的值就是后续调用 `addJob` 时传入的 `jobHandlerName`。

---

## 三、SchedulerManager 调度管理

注入 `SchedulerManager` 操作 Quartz 任务：

```java
@Resource
private SchedulerManager schedulerManager;
```

### 3.1 添加任务

```java
schedulerManager.addJob(
    1L,                        // jobId：业务层任务ID（用于日志关联）
    "xxxSyncJobHandler",       // jobHandlerName：JobHandler 的 Bean 名称
    "{\"type\":\"full\"}",     // jobHandlerParam：传给 execute() 的参数
    "0 */5 * * * ?",           // cronExpression：Cron 表达式
    3,                         // retryCount：失败重试次数（0 = 不重试）
    5000                       // retryInterval：重试间隔（毫秒）
);
```

### 3.2 修改任务

```java
// 修改 Cron 表达式、参数及重试配置（不能修改 handler 名称）
schedulerManager.updateJob(
    "xxxSyncJobHandler",
    "{\"type\":\"incremental\"}",
    "0 */10 * * * ?",
    2,
    3000
);
```

### 3.3 删除任务

```java
schedulerManager.deleteJob("xxxSyncJobHandler");
```

### 3.4 暂停/恢复任务

```java
// 暂停（任务停止触发，但不删除）
schedulerManager.pauseJob("xxxSyncJobHandler");

// 恢复（继续按 Cron 触发）
schedulerManager.resumeJob("xxxSyncJobHandler");
```

### 3.5 立即触发一次

```java
// 立即执行一次，不影响原有 Cron 调度
schedulerManager.triggerJob(1L, "xxxSyncJobHandler", "{\"type\":\"manual\"}");
```

---

## 四、实现任务日志服务

本模块执行任务时，会自动调用 `JobLogFrameworkService` 记录日志。需要在业务模块中实现此接口：

```java
import com.zdpx.pxframework.job.service.JobLogFrameworkService;
import org.springframework.stereotype.Service;

@Service
public class JobLogFrameworkServiceImpl implements JobLogFrameworkService {

    @Resource
    private XxxJobLogMapper jobLogMapper;

    @Override
    public Long createJobLog(Long jobId, LocalDateTime beginTime,
                             String jobHandlerName, String jobHandlerParam, Integer executeIndex) {
        // 创建日志记录，返回日志ID
        XxxJobLog log = new XxxJobLog();
        log.setJobId(jobId);
        log.setBeginTime(beginTime);
        log.setHandlerName(jobHandlerName);
        log.setHandlerParam(jobHandlerParam);
        log.setExecuteIndex(executeIndex);
        jobLogMapper.insert(log);
        return log.getId();
    }

    @Override
    public void updateJobLogResultAsync(Long logId, LocalDateTime endTime,
                                        Integer duration, boolean success, String result) {
        // 异步更新日志结果
        XxxJobLog log = new XxxJobLog();
        log.setId(logId);
        log.setEndTime(endTime);
        log.setDuration(duration);
        log.setSuccess(success);
        log.setResult(result);
        jobLogMapper.updateById(log);
    }
}
```

---

## 五、Cron 表达式参考

| 表达式 | 说明 |
|--------|------|
| `0 */5 * * * ?` | 每5分钟执行 |
| `0 0 * * * ?` | 每小时整点执行 |
| `0 0 2 * * ?` | 每天凌晨2点执行 |
| `0 0 9-17 * * MON-FRI` | 工作日9-17点每小时执行 |
| `0 0/30 9-17 * * ?` | 工作时间内每30分钟执行 |

---

## 六、多实例防重

多个实例是否由 Quartz 自身防重，取决于业务是否正确配置并共享 Quartz 集群存储；不能仅凭引入本组件假设已经启用集群模式。

需要额外使用 Redis 锁时，优先使用 `executeWithLock`，避免混淆等待时间和持有时间：

```java
@Component("xxxSyncJobHandler")
public class XxxSyncJobHandler implements JobHandler {

    @Resource
    private RedisLockService redisLockService;

    @Resource
    private XxxService xxxService;

    @Override
    public String execute(String param) {
        return redisLockService.executeWithLock("lock:job:xxx-sync", () -> {
            xxxService.syncData(param);
            return "同步完成";
        });
    }
}
```

> `tryLock(lockKey, leaseTime)` 的第二个参数是**持锁时间（秒）**，该 API 使用零等待获取锁；禁止用 `leaseTime = 0` 表达“不等待”。只有确实需要“获取失败后跳过”语义时才使用手动模式，并在成功持锁后进入 `try/finally`。

---

## 七、注意事项

- **`JobHandler` Bean 名唯一性**：`@Component` 的 value 就是任务标识，全服务内不能重复
- **`execute` 异常会自动重试**：按 `retryCount` 和 `retryInterval` 配置，超过重试次数后任务标记失败
- **`@DisallowConcurrentExecution`**：框架内部已声明，同一任务不会并发执行，无需额外处理
- **参数建议使用 JSON**：`jobHandlerParam` 为字符串，复杂参数建议序列化为 JSON
- **`JobLogFrameworkService` 是执行期依赖**：Quartz 创建 `JobHandlerInvoker` 并执行任务时需要该 Bean；缺失时不应笼统判断为应用必然启动失败，而会导致任务创建或执行失败
- **Scheduler 可处于禁用状态**：没有 `Scheduler` Bean 时应用仍会创建 `SchedulerManager`，调用其调度 API 才会抛出“定时任务已禁用”
