# 数据层规范

> **所属**：px-framework 开发规范分卷（对应原 `SKILL.md` 第四章）
> **加载时机**：编写 Entity / Mapper / Service 实现 / 构建 QueryWrapper / 建表 DDL / 定义错误码
> **相关分卷**：[项目结构](./project-structure.md) · [命名与代码](./naming-and-code.md) · [接口层](./web-layer.md) · [配置基础设施](./infrastructure.md) · [团队协作](./team-collaboration.md)
> **组件详情**：[`../modules/px-database-spring-boot-starter.md`](../modules/px-database-spring-boot-starter.md) · [`../modules/px-data-permission-spring-boot-starter.md`](../modules/px-data-permission-spring-boot-starter.md) · [`../modules/px-common-core.md`](../modules/px-common-core.md)

---

## 4.1 强制规则

1. **所有 Entity 继承 `BaseEntity`**（含数据权限时继承 `BasePermissionEntity`），主键为 `String`（雪花 ID）
2. **每张表必须有 `delete_status TINYINT DEFAULT 0` 字段**（逻辑删除，MyBatis Plus 自动过滤）
3. **禁止手动赋值 `creator`/`createTime`**，框架自动填充
4. **Service 不返回 Web 层 `Result`**；纯命令返回 `void`，需要反馈时返回 ID、Vo 或明确业务结果，错误统一 `throw new GlobalException(...)`
5. 通用时间/排序条件可由 `QueryWrapper` 承载，业务字段条件使用 `wrapper.lambda()` 或 `LambdaQueryWrapper`（见 [命名与代码 2.6](./naming-and-code.md#26-数据查询规范)）
6. 跨 Service 调用禁止传递 `Wrapper`（见 [命名与代码 2.6](./naming-and-code.md#26-数据查询规范)）

## 4.2 Entity 模板

```java
@Data
@EqualsAndHashCode(callSuper = false)
@Accessors(chain = true)
@TableName
public class XxxEntity extends BaseEntity {
    // 需要数据权限时改为：extends BasePermissionEntity

    @Schema(description = "名称")
    private String name;

    @Schema(description = "状态（0正常 1禁用）")
    private Integer status;
}
```

## 4.3 查询参数模板（BaseSearch）

```java
@Data
@EqualsAndHashCode(callSuper = false)
public class XxxQuery extends BaseSearch {
    // BaseSearch 内置：startDate / endDate / sortBy（驼峰，自动转下划线）/ sort（asc|desc）
    private String name;
    private Integer status;
}
```

## 4.4 Mapper 接口模板

```java
@Mapper
public interface XxxMapper extends BaseMapper<XxxEntity> {
    // 简单 CRUD 由 MyBatis Plus 自动生成，无需手写
    // 复杂查询在此声明方法，SQL 写在 resources/mapping/XxxMapper.xml 中
}
```

## 4.5 Service 标准模板

```java
// 接口：对外暴露业务语义，不暴露 Wrapper 或 Web 层 Result
public interface XxxService extends IService<XxxEntity> {
    PageResult<XxxVo> search(Long size, Long page, XxxQuery query);
    XxxVo detail(String id);
    XxxVo add(XxxForm form);
    void updateXxx(String id, XxxForm form);
    void deleteById(String id);
}

// 实现：统一负责分页、条件构建和对象转换
@Service
public class XxxServiceImpl extends ServiceImpl<XxxMapper, XxxEntity> implements XxxService {

    @Resource
    private XxxConverter xxxConverter;

    @Override
    public PageResult<XxxVo> search(Long size, Long page, XxxQuery query) {
        long current = page == null || page <= 0 ? 1L : page;
        long pageSize = size == null || size <= 0 ? 10L : size;
        Page<XxxEntity> pageParam = page(new Page<>(current, pageSize), buildWrapper(query));
        return new PageResult<>(pageParam.getTotal(), pageParam.getSize(), pageParam.getCurrent(),
                xxxConverter.entityList2VoList(pageParam.getRecords()));
    }

    @Override
    public XxxVo detail(String id) {
        XxxEntity entity = getById(id);
        if (entity == null) throw new GlobalException(XxxCodeMsg.XXX_NOT_EXIST);
        return xxxConverter.entity2Vo(entity);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public XxxVo add(XxxForm form) {
        long count = count(new LambdaQueryWrapper<XxxEntity>().eq(XxxEntity::getName, form.getName()));
        if (count > 0) throw new GlobalException(XxxCodeMsg.XXX_NAME_EXIST.fillArgs(form.getName()));
        XxxEntity entity = xxxConverter.form2Entity(form);
        save(entity);
        return xxxConverter.entity2Vo(entity);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void updateXxx(String id, XxxForm form) {
        XxxEntity entity = getById(id);
        if (entity == null) throw new GlobalException(XxxCodeMsg.XXX_NOT_EXIST);
        xxxConverter.updateEntity(form, entity);
        updateById(entity);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void deleteById(String id) {
        if (getById(id) == null) throw new GlobalException(XxxCodeMsg.XXX_NOT_EXIST);
        removeById(id);
    }

    private QueryWrapper<XxxEntity> buildWrapper(XxxQuery query) {
        QueryWrapper<XxxEntity> wrapper = new QueryWrapper<>();
        BaseSearchHandler.fillSearchWrapper(query, wrapper);
        wrapper.lambda()
            .like(StringUtils.isNotBlank(query.getName()), XxxEntity::getName, query.getName())
            .eq(query.getStatus() != null, XxxEntity::getStatus, query.getStatus());
        return wrapper;
    }
}
```

## 4.6 达梦数据库建表规范

底层数据库采用**达梦数据库（DM）**，建表须遵守：

- **表名与字段名使用大写字母**（DM 默认大小写不敏感，团队统一大写）
- **表名用单数名词**（`USER_INFO` 而非 `USER_INFOS`）
- 布尔类型用 `IS_XXX TINYINT`（1=是，0=否），不使用 `BOOLEAN`/`BIT`
- 小数类型用 `DECIMAL`，**禁止 `FLOAT`/`DOUBLE`**（精度损失）
- 字符串用 `VARCHAR2`；长度超过 5000 时改用 `TEXT` 并单独建表
- **禁止物理外键**，采用逻辑外键（避免级联锁影响并发）
- **禁止存储过程**（难调试、无移植性）
- **必备字段**：`ID`、`CREATE_TIME`、`UPDATE_TIME`、`DELETE_STATUS`、`CREATOR`、`EDITOR`

## 4.7 错误码规范

- 错误码 = **来源字母前缀（1位）+ 五位数字编号**，共 6 位
- 来源前缀：`A`=用户侧异常，`B`=系统侧异常，`C`=第三方异常
- 框架通用段：`A00001-A00999` / `B00001-B00999`（已占用，勿重复）
- 各微服务自定义段：**微服务间步长间距 1000**，**同微服务各大类间距 100**
- 新服务编号段需在团队内申请，避免不同服务出现相同错误码

```java
// vo/codemsg/{Module}CodeMsg.java
public class {Module}CodeMsg extends CodeMsg {
    // 示例：本模块分配到 A01100 起 → 权限类 A01101-A01199，资源类 A01201-A01299
    public static final CodeMsg XXX_NOT_EXIST  = new CodeMsg("A01101", "xxx不存在");
    public static final CodeMsg XXX_NAME_EXIST = new CodeMsg("A01102", "xxx名称[%s]已存在");
    public static final CodeMsg XXX_IN_USE     = new CodeMsg("A01103", "xxx正在使用，无法删除");
}
```

## 4.8 数据层检查清单

- [ ] Entity 继承 `BaseEntity`，无多余的 `id`/`createTime` 等字段
- [ ] 每张表的 DDL 中有 `delete_status TINYINT NOT NULL DEFAULT 0`
- [ ] 建表时表名/字段名为大写单数名词，无物理外键、无存储过程
- [ ] Mapper 含 `@Mapper` 注解
- [ ] Service 操作方法加了 `@Transactional(rollbackFor = Exception.class)`
- [ ] 条件查询全部使用 `LambdaQueryWrapper`
- [ ] 跨 Service 查询没有传递 `Wrapper`，而是调用对方封装的查询方法
- [ ] 错误码编号段在项目内唯一，不与其他模块冲突
- [ ] 如需数据权限，Entity 继承 `BasePermissionEntity` 并在启动类注册规则
