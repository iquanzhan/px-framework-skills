# px-log-spring-boot-starter 开发者指南

> **模块职责**：通过 `@OperateLog` 注解自动采集 Controller 方法的操作信息（操作人、请求参数、响应结果、耗时等），并异步推送至操作日志服务（`px-system`）持久化存储。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-log-spring-boot-starter</artifactId>
</dependency>
```

---

## 二、`@OperateLog` 注解

包路径：`com.zdpx.pxframework.log.annotations.OperateLog`，作用于 **Controller 方法**。

```java
import com.zdpx.pxframework.log.annotations.OperateLog;
import com.zdpx.pxframework.log.enums.OperateTypeEnum;

@OperateLog(type = OperateTypeEnum.CREATE)
@PostMapping
public Result<XxxVo> add(@RequestBody XxxForm form) { ... }
```

### 注解属性说明

| 属性 | 类型 | 默认值 | 说明 |
|------|------|--------|------|
| `type` | `OperateTypeEnum` | `CREATE` | 操作类型（必填） |
| `module` | `String` | `""` | 操作模块名；为空时读取 `@Tag(name)` |
| `name` | `String` | `""` | 操作名称；为空时读取 `@Operation(summary)` |
| `level` | `LogLevelEnum` | `DETAIL` | 日志级别 |
| `businessType` | `int` | `-1` | 自定义业务操作类型 |
| `enable` | `boolean` | `true` | 是否记录日志 |
| `logArgs` | `boolean` | `true` | 是否记录请求参数 |
| `logResultData` | `boolean` | `true` | 是否记录响应数据 |

---

## 三、操作类型枚举（OperateTypeEnum）

| 枚举值 | 适用场景 |
|--------|---------|
| `CREATE` | 新增数据 |
| `UPDATE` | 修改数据 |
| `DELETE` | 删除数据 |
| `GET` | 查询（一般不建议记录，日志量大） |
| `EXPORT` | 导出文件 |
| `IMPORT` | 导入文件 |
| `OTHER` | 其他无法归类的操作 |

---

## 四、触发边界与标准使用方式

`@OperateLog` 不是唯一触发入口。当前切面拦截 `com.zdpx..*.controller.*Controller` 的公共方法：显式使用 `@OperateLog` 会按注解配置处理；仅使用 `@Operation` 的非 GET 操作也可能被记录。若必须关闭某个操作的记录，显式声明 `@OperateLog(enable = false)`。

持久化还有一个运行时前提：当前 `OperateLogAspect` 只有在 `SecurityContextHolder` 中存在 `LoginUser` 时才调用 `OperateLogFrameworkService`。匿名请求可能仍输出 HTTP 日志，但不会按当前路径持久化操作日志。

`module` 和 `name` 为空时，框架自动读取 `@Tag(name)` 和 `@Operation(summary)`，通常无需手动填写：

```java
@Tag(name = "xxx管理")           // 对应 module
@RestController
@RequestMapping("/xxx")
public class XxxController implements XxxControllerApi {

    // 自动 module="xxx管理", name="新增xxx"
    @OperateLog(type = OperateTypeEnum.CREATE)
    @Operation(summary = "新增xxx")
    @PostMapping
    public Result<XxxVo> add(@RequestBody @Validated(AddGroup.class) XxxForm form) { ... }

    // 自动 module="xxx管理", name="修改xxx"
    @OperateLog(type = OperateTypeEnum.UPDATE)
    @Operation(summary = "修改xxx")
    @PutMapping("/{id}")
    public Result<Boolean> updateById(...) { ... }

    // 自动 module="xxx管理", name="删除xxx"
    @OperateLog(type = OperateTypeEnum.DELETE)
    @Operation(summary = "删除xxx")
    @DeleteMapping("/{id}")
    public Result<Boolean> deleteById(...) { ... }

    // 导出不记录响应体（响应为文件流，记录无意义）
    @OperateLog(type = OperateTypeEnum.EXPORT, logResultData = false)
    @Operation(summary = "导出xxx")
    @PostMapping("/export")
    public void export(XxxQuery query, HttpServletResponse response) { ... }

    // 导入不记录请求参数（参数为文件ID，无需记录详情）
    @OperateLog(type = OperateTypeEnum.IMPORT, logArgs = false)
    @Operation(summary = "导入xxx")
    @PostMapping("/import")
    public Result<Boolean> importData(@RequestParam String fileId) { ... }
}
```

---

## 五、手动指定模块名和操作名

当方法名或 Swagger 注解不能清晰表达业务含义时，手动指定：

```java
// 明确指定操作信息
@OperateLog(module = "用户管理", name = "重置密码", type = OperateTypeEnum.UPDATE)
@PutMapping("/reset-pwd/{id}")
public Result<Boolean> resetPwd(@PathVariable String id) { ... }

// 特殊状态变更操作
@OperateLog(module = "工单管理", name = "工单审批", type = OperateTypeEnum.OTHER)
@PostMapping("/{id}/approve")
public Result<Boolean> approve(@PathVariable String id, @RequestBody ApproveForm form) { ... }
```

---

## 六、日志级别（LogLevelEnum）

| 枚举值 | 说明 |
|--------|------|
| `DETAIL` | 详细模式（默认），记录请求参数和响应数据 |
| `SIMPLE` | 简洁模式，仅记录操作元数据，不记录参数和响应 |

```java
// 高频操作使用 SIMPLE 减少存储压力
@OperateLog(type = OperateTypeEnum.UPDATE, level = LogLevelEnum.SIMPLE)
@PutMapping("/{id}/online")
public Result<Boolean> goOnline(@PathVariable String id) { ... }
```

---

## 七、开关配置

```yaml
px:
  logging:
    operator-log:
      enabled: true    # false = 关闭操作日志记录（仍会执行 @OperateLog 切面，但不会推送到存储服务）
    http-log:
      enabled: true    # false = 关闭 API 请求日志输出（http 请求进出参/响应/耗时的控制台打印）
```

---

## 八、自定义日志存储（无需 px-system 时）

默认情况下，日志通过 Feign 推送到 `px-system` 服务存储。若不部署 `px-system`，可自定义实现 `OperateLogFrameworkService` 接口改为本地存储或发送到 MQ：

```java
import com.zdpx.pxframework.log.dto.OperateLogModelDto;
import com.zdpx.pxframework.log.service.OperateLogFrameworkService;
import com.zdpx.pxframework.core.pojo.LoginUser;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Service;

@Service
public class CustomOperateLogService implements OperateLogFrameworkService {

    /**
     * 异步记录操作日志
     *
     * @param reqVO     操作日志对象信息
     * @param loginUser 登录用户（当前切面只在非 null 时调用此服务）
     */
    @Async
    @Override
    public void createOperateLogAsync(OperateLogModelDto reqVO, LoginUser loginUser) {
        // 自定义处理：写入本地数据库、发送 MQ、写文件等
        reqVO.setCreator(loginUser != null ? loginUser.getId() : "");
        operateLogMapper.insert(convert(reqVO));
    }
}
```

> **两个参数**：`OperateLogFrameworkService.createOperateLogAsync` 接收 `OperateLogModelDto` 和 `LoginUser`，日志数据和当前用户分离传入，方便自定义实现记录。

---

## 九、数据变更审计

操作日志记录接口调用行为；数据审计记录 Service 写操作前后的对象状态。两者职责不同，可以同时使用：

```java
@Override
@AuditLog(keyField = "id", remark = "修改部门")
@Transactional(rollbackFor = Exception.class)
public void updateDepartment(DepartmentForm form) {
    DepartmentEntity entity = getById(form.getId());
    // 校验并更新
}
```

### 9.1 `@AuditLog` 约束

| 属性 | 默认值 | 当前行为 |
| --- | --- | --- |
| `module` | 空 | 空时读取 `spring.application.name` |
| `keyField` | `id` | 以方法第一个参数为 SpEL 根对象解析业务 ID；直接 ID 使用 `#root` |
| `remark` | 空 | 当前按普通字符串写入，不执行 SpEL |
| `snapshotMethod` | `getById` | 在目标 Service 上查找同名、单参数 public 方法并以字符串业务 ID 调用 |

- 注解标在 Service 实现类的 public 变更方法，保证 AOP 与快照方法可访问。
- 新增操作若 ID 在保存后回填到第一个参数，切面会在执行后再次解析；如果 ID 不在第一个参数中，需调整命令对象或审计策略。
- 快照方法抛 `GlobalException` 时视为快照不可用，适配新增前和删除后的“数据不存在”；其他快照异常记录 warn，不阻断主业务。
- before/after 均为空时跳过落库；仅 UPDATE 计算字段 Diff。

### 9.2 脱敏与 Diff

敏感字段使用 `@AuditMask`：

```java
@AuditMask
private String password;
```

审计 JSON 将字段值掩码，Diff 跳过该字段。Diff 是字段级浅比较：集合与嵌套对象不会递归生成元素级差异；聚合对象需要自定义稳定、有序的快照方法。

### 9.3 配置与持久化 SPI

```yaml
px:
  logging:
    audit:
      enabled: true
```

`px.logging.audit.enabled` 默认 true。默认 `AuditLogFrameworkServiceImpl` 通过 `RemoteAuditLogService` 异步投递到 `px-system`；它在线程中恢复 `LoginUser`，并在 `finally` 清理 `SecurityContextHolder`。

自定义持久化只需声明 `AuditLogPersistService` Bean，默认实现会因 `@ConditionalOnMissingBean` 退让。自定义异步实现同样必须显式传递并清理认证上下文，失败处理不得反向影响主事务。

---

## 十、注意事项

- **操作日志标在 Controller**：Service 层不使用 `@OperateLog`
- **数据审计标在 Service**：变更方法使用 `@AuditLog`，快照方法需为可访问的单参数方法
- **查询接口不建议加操作日志**：`GET` 日志量极大，只在必要时开启
- **文件导出关闭响应记录**：`logResultData = false`，避免将文件流序列化到日志
- **日志异步推送**：推送失败不影响主业务；必须保留可观测日志并清理线程上下文
- **默认依赖 `px-system`**：未部署系统服务时提供自定义持久化实现，或关闭对应日志能力
