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

## 六、多实例防重（结合 RedisLockService）

多个微服务实例共享同一个 Quartz 调度表时，Quartz 集群模式已内置防重（同一任务同一时刻只有一个节点执行）。

若使用内存模式（单节点 Quartz），需配合分布式锁防止多实例重复执行：

```java
@Component("xxxSyncJobHandler")
public class XxxSyncJobHandler implements JobHandler {

    @Resource
    private RedisLockService redisLockService;

    @Resource
    private XxxService xxxService;

    @Override
    public String execute(String param) throws Exception {
        String lockKey = "lock:job:xxx-sync";
        // 获取不到锁直接跳过（其他实例正在执行）
        boolean locked = redisLockService.tryLock(lockKey, 0);
        if (!locked) {
            return "其他实例正在执行，跳过";
        }
        try {
            xxxService.syncData(param);
            return "同步完成";
        } finally {
            redisLockService.unlock(lockKey);
        }
    }
}
```

---

## 七、注意事项

- **`JobHandler` Bean 名唯一性**：`@Component` 的 value 就是任务标识，全服务内不能重复
- **`execute` 异常会自动重试**：按 `retryCount` 和 `retryInterval` 配置，超过重试次数后任务标记失败
- **`@DisallowConcurrentExecution`**：框架内部已声明，同一任务不会并发执行，无需额外处理
- **参数建议使用 JSON**：`jobHandlerParam` 为字符串，复杂参数建议序列化为 JSON
- **`JobLogFrameworkService` 必须实现**：未实现会导致启动报错，若不需要记录日志可提供空实现
