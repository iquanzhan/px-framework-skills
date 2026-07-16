# px-data-permission-spring-boot-starter 开发者指南

> **模块职责**：基于当前登录用户的角色与部门范围，对 MyBatis Plus 查询自动注入 SQL 过滤条件，实现行级数据权限控制。无需业务代码手动拼接条件，框架在 SQL 执行前自动处理。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-data-permission-spring-boot-starter</artifactId>
</dependency>
```

> 本模块依赖 `px-security-spring-boot-starter`（获取当前登录用户信息），需同时引入。

---

## 二、启动类注册权限规则

在 **启动类** 中声明一个 `DeptDataPermissionRuleCustomizer` Bean，指定哪些实体类需要参与数据权限过滤：

```java
import com.zdpx.pxframework.datapermission.rule.DeptDataPermissionRuleCustomizer;

@Bean
public DeptDataPermissionRuleCustomizer myDeptDataPermissionRuleCustomizer() {
    return rule -> {
        // 按部门过滤：自动在查询中追加 dept_id = '当前用户部门' 或子部门条件
        // 使用默认字段名 dept_id
        rule.addDeptColumn(XxxEntity.class);

        // 按用户过滤：自动追加 user_id = '当前用户ID' 条件
        // 使用默认字段名 user_id（通常与 addDeptColumn 搭配使用）
        rule.addUserColumn(XxxEntity.class);

        // 指定自定义字段名（实体表中字段不是默认名时使用）
        rule.addDeptColumn(YyyEntity.class, "create_dept_id");
        rule.addUserColumn(YyyEntity.class, "create_user_id");
    };
}
```

---

## 三、实体类继承规范

需要参与数据权限过滤的实体类，继承 `BasePermissionEntity` 而非直接继承 `BaseEntity`：

```java
import com.zdpx.pxframework.core.entity.BasePermissionEntity;

@Data
@EqualsAndHashCode(callSuper = false)
@Accessors(chain = true)
@Schema(description = "xxx信息表")
public class XxxEntity extends BasePermissionEntity {
    // 业务字段...
}
```

### BasePermissionEntity 在 BaseEntity 基础上额外提供的字段

| 字段 | 类型 | 说明 |
|------|------|------|
| `deptId` | `String` | 创建人所在部门ID，INSERT 时自动填充 |
| `searchDataPermission` | `String` | 框架内部使用，`transient` 字段，不映射数据库 |

> 注意：`deptId` 字段由 `DeptMetaObjectHandler` 在 INSERT 时自动注入当前登录用户的 `departmentId`，无需业务代码手动赋值。

### 3.1 实际激活条件

数据权限不是“引入依赖或继承基类后自动对所有表生效”，而是依赖以下完整链路：

```text
引入组件
  → 提供 DataPermissionFrameworkService
  → 声明 DeptDataPermissionRuleCustomizer Bean
  → 注册目标实体对应的部门列或用户列
  → DataPermissionInterceptor 对命中表的查询追加条件
```

`BasePermissionEntity` 只提供 `deptId` 和内部标识字段；真正决定某张表是否过滤的是 `DeptDataPermissionRuleCustomizer` 中的规则注册。

---

## 四、`@DataPermission` 注解

默认情况下，引入本模块后**所有查询均开启数据权限**。可使用 `@DataPermission` 注解在方法或类上进行精细控制：

```java
import com.zdpx.pxframework.datapermission.annotation.DataPermission;

// 在 Service 方法上关闭数据权限（适用于后台统计、定时任务等场景）
@DataPermission(enable = false)
public List<XxxEntity> listAll() {
    return list();
}

// 只启用指定规则（精细控制，仅生效某一条权限规则）
@DataPermission(includeRules = {"DeptDataPermissionRule"})
public List<XxxEntity> listByDept() {
    return list();
}

// 排除指定规则（其余规则仍生效）
@DataPermission(excludeRules = {"DeptDataPermissionRule"})
public List<XxxEntity> listWithoutDept() {
    return list();
}
```

### 注解属性说明

| 属性 | 默认值 | 说明 |
|------|--------|------|
| `enable` | `true` | 是否开启数据权限；设为 `false` 则该方法跳过所有权限过滤 |
| `includeRules` | `{}` | 仅启用指定规则；为空时全部规则生效 |
| `excludeRules` | `{}` | 排除指定规则；为空时不排除任何规则；优先级低于 `includeRules` |

---

## 五、数据权限类型

权限规则由登录用户的 `角色数据权限范围` 决定，框架支持以下几种类型（由 `px-system` 模块的角色配置决定）：

| 权限类型 | 说明 |
|----------|------|
| 全部数据 | 不追加任何过滤条件，可查看所有数据 |
| 本部门及子部门 | `dept_id IN (当前部门ID及所有子部门ID列表)` |
| 仅本部门 | `dept_id = 当前用户部门ID` |
| 仅本人 | `user_id = 当前用户ID` |
| 自定义部门 | `dept_id IN (角色配置的自定义部门ID列表)` |

---

## 六、常见使用场景

### 场景 1：普通业务查询（自动生效，无需任何代码）

只需实体类继承 `BasePermissionEntity`，并在启动类注册规则，查询时框架自动过滤：

```java
// Service 中直接使用 MyBatis Plus 标准查询，框架自动注入权限条件
public List<XxxEntity> list(XxxQuery query) {
    return this.list(new LambdaQueryWrapper<XxxEntity>()
            .like(StringUtils.isNotBlank(query.getName()), XxxEntity::getName, query.getName()));
    // 实际执行 SQL：... WHERE name LIKE ? AND dept_id IN (...)
}
```

### 场景 2：系统统计/定时任务（关闭数据权限）

```java
// 定时任务中统计全量数据，不受用户权限限制
@DataPermission(enable = false)
public long countAll() {
    return this.count();
}
```

### 场景 3：导出全部本人数据

```java
// 导出时只查当前用户自己的数据
@DataPermission(includeRules = {"DeptDataPermissionRule"})
public List<XxxEntity> listForExport(String userId) {
    return list(new LambdaQueryWrapper<XxxEntity>()
            .eq(XxxEntity::getUserId, userId));
}
```

---

## 七、注意事项

- **注册规则是必要前提**：如果不在启动类中调用 `addDeptColumn` / `addUserColumn` 注册实体，即使实体继承了 `BasePermissionEntity`，该实体也不会被过滤
- **字段名必须匹配**：`addDeptColumn(XxxEntity.class)` 默认使用数据库字段名 `dept_id`，如果表中字段名不同，必须使用 `addDeptColumn(XxxEntity.class, "实际字段名")`
- **`@DataPermission(enable=false)` 作用范围**：注解加在 Service 方法上时，仅对该方法的直接调用生效；内部调用其他 Service 方法时，需在被调用方法上分别注解
- **不影响新增/修改/删除**：数据权限仅作用于 SELECT 查询，INSERT/UPDATE/DELETE 不受影响
- **`deptId` 自动填充**：`BasePermissionEntity.deptId` 在 INSERT 时由框架自动注入当前用户的 `departmentId`，业务代码无需手动设置
