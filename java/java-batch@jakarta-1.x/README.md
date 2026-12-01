除了 **Temporal（拉链表闭链/生效）** 和 **Outbox（发件箱轮询投递）** 之外，在企业级数据建模（尤其是 CRM、计费、订单和分布式系统）中，还有以下 **8 种高度依赖后台定时/轮询任务（`@job`）的经典设计模式**。下面给出它们的标准定义、运行机制及对应的 `modelbase` 注解落地方案：

---

### 1. TTL 过期清理模式（Time-To-Live / Expiration Sweeper）
*   **准确定义**：为具有短暂生命周期的临时数据显式赋予绝对过期时间戳（`expires_at`）或存活时长（TTL），由后台定时任务周期性扫描并永久销毁已过期记录（或直接 `DROP PARTITION`），以防止数据表无限膨胀并失效过期凭证。
*   **核心机制**：不依赖业务读取时惰性删除，而是通过定时任务主动回收存储空间与索引效率。
*   **典型场景**：短信验证码、分布式幂等收件箱（`tn_consumer_inbox`）、会话/Token 表、临时生成的 `@xlsx` 导出任务文件。
*   **`modelbase` 对应**：`@ttl(by='created_time', duration='7d')`

---

### 2. 冷热分离与数据归档模式（Cold-Hot Data Tiering / Archiving）
*   **准确定义**：按业务活跃度与时间窗口，将处于终态且超过在线保留期的历史业务数据，通过后台批处理任务从高 IOPS 的在线热表（OLTP）迁移至低成本冷存储（归档库、历史表或对象存储），校验一致后再从热表移除的模式。
*   **与 TTL 的区别**：TTL 数据过期后**直接销毁**；归档数据是核心业务资产，**不可丢失**，只是从热库降级到冷库（如 1 年前的已完结工单、3 年前的审计日志 `tn_sys_auditlog`）。
*   **典型场景**：CRM 3 年前已终止的合同与跟进记录、计费历史账单明细归档。
*   **`modelbase` 对应**：`@archive(by='closed_time', retention='365d', target='tn_crm_ctrt_arc')`

---

### 3. 状态超时看门狗模式（Deadline Watchdog / Delayed State Transition）
*   **准确定义**：在有状态实体上持久化一个截止时间点（`deadline_at` / `recycle_at`），由后台定时任务周期性扫描“处于特定中间态且已越过截止时间”的记录，自动驱动状态机（`@transition`）完成超时流转或资源回收。
*   **核心机制**：利用数据库持久化时间窗口替代内存定时器（防止服务重启导致定时任务丢失），常见查询形式为 `WHERE status = ? AND deadline_at <= NOW()`。
*   **典型场景**：
    *   CRM 线索/客户**公海自动回收**（销售认领后 7 天未写跟进记录 `activity`，自动退回公海）；
    *   合同到期自动终止（`expiry_date < CURRENT_DATE` 自动触发 `EXPIRE`）；
    *   计费逾期未付款自动停机（`SUSPEND`）。
*   **`modelbase` 对应**：`@deadline(field='recycle_at', onExpire='DISCARD')`

---

### 4. 租约回收与僵尸清理模式（Lease / Heartbeat Reaper）
*   **准确定义**：将资源的排他性占用设计为有时限的“租约（Lease）”，持有者必须持续续约（更新 `lease_until` / 心跳时间）；当持有节点崩溃或客户端掉线无法主动释放锁时，后台回收任务（Reaper）负责识别租约过期记录并重置状态，避免资源永久死锁。
*   **核心机制**：`WHERE state = 'LOCKED' AND lease_until < NOW()`。
*   **典型场景**：后台批处理任务抢占表（如某节点拿到一批账单计算任务后宕机）、CRM 客户外呼/审批锁定抢占、导入任务执行中卡死状态复位。
*   **`modelbase` 对应**：`@lease(field='locked_until', timeout='5m')`

---

### 5. Saga 挂起恢复与补偿模式（Saga Recovery & Compensation）
*   **准确定义**：在跨服务分布式长事务中，将编排流程的执行状态、已完成步骤和超时阈值持久化为状态日志表；当协调器或下游节点中途宕机导致事务停滞在 `PENDING` / `COMPENSATING` 中间态时，由后台扫表任务探测超时实例并驱动断点重试或逆向补偿回滚。
*   **核心机制**：保证分布式事务在进程崩溃场景下依然具备“最终完成或最终回滚”的自愈能力。
*   **典型场景**：CRM 合同审批通过 → 调计费开户 → 扣减库存/配额 → 发欢迎邮件，其中某步超时宕机后的自动续跑或逆向撤销。
*   **`modelbase` 对应**：`@saga(timeout='10m', retryLimit=5)`

---

### 6. CQRS 读模型增量投影与汇总刷新模式（Materialized Summary / Watermark Projection）
*   **准确定义**：为避免在线查询高昂的多表 `JOIN` 和 `COUNT/SUM` 聚合，建立独立的数据汇总表或反范式宽表（读模型），并维护一个处理水位线（`watermark` / `last_seq` / `last_updated_at`）；由后台定时任务按水位线增量拉取写模型变更，重新计算并刷新读模型。
*   **核心机制**：用最终一致性换取极致查询性能（当未引入 Flink/CDC 实时流计算时，这是最稳健的增量物化方案）。
*   **典型场景**：CRM 销售业绩漏斗统计表、客户维度汇总（关联商机总金额、最近一次跟进时间、累计沟通次数 `customer_meta`）。
*   **`modelbase` 对应**：`@projection(source=['opportunity', 'activity'], watermark='updated_time')`

---

### 7. 跨系统对账与一致性修复模式（Reconciliation / Anti-Entropy Pattern）
*   **准确定义**：在存在异步消息、缓存或外部系统交互的架构中，由后台定时任务按固定时间窗口对两个独立的“事实源（Source of Truth）”进行全量或增量比对，识别单边账、状态漂移或金额不一致，并自动触发补偿修复或生成差异工单。
*   **核心机制**：属于异步系统（如 Kafka/Outbox）的最后一道防线——即使消息中间件出现极端丢失或人工改库，也能通过“反熵（Anti-Entropy）”找平。
*   **典型场景**：
    *   CRM 合同生效记录 vs 计费系统 `tn_bil_acct` 账户状态核对；
    *   `tn_bil_acct` 账单流水 vs 第三方支付渠道日终对账单；
    *   Redis 缓存计数 vs 数据库实际行数核对。
*   **`modelbase` 对应**：`@reconcile(peer='billing.account', window='1d')`

---

### 8. 软删除延迟物理清除 / 合规匿名化模式（Delayed Purge / Tombstone Erasure）
*   **准确定义**：将业务上的“逻辑删除（打上 `deleted_at` 墓碑标记）”与物理销毁解耦，保留一段冷静期/可恢复窗口；超过保留期限后，由后台批处理任务执行分批物理 `DELETE` 或不可逆 PII 字段匿名化覆盖（脱敏清洗）。
*   **与 TTL 的区别**：软删除记录通常因外键关联、误删找回或监管审计要求，不能立即删除；但长期积累又会产生大量“墓碑行”拖慢索引，且受 GDPR/个人信息保护法“被遗忘权”约束必须最终抹除隐私。
*   **典型场景**：客户/联系人注销账号 30 天冷静期满后，后台任务将其手机号、姓名不可逆抹除（保留匿名化 ID 供历史账务关联）。
*   **`modelbase` 对应**：`@soft_delete(purgeAfter='30d', strategy='ANONYMIZE')`

---

### 一览对照表（方便你规划 `modelbase` 注解体系）

| 模式名称 | 核心驱动字段 | 后台 `@job` 动作 | 适用表举例 |
| :--- | :--- | :--- | :--- |
| **TTL 过期清理** | `expires_at` / `created_time` | 物理删除 / `DROP PARTITION` | 验证码、收件箱去重表 |
| **冷热分离归档** | `closed_time` / `logged_time` | 搬迁至冷表并校验后清理热表 | 历史合同、审计日志 |
| **状态超时看门狗** | `status` + `deadline_at` | 触发 `@transition` 状态流转 | 公海回收、合同到期 |
| **租约僵尸回收** | `state` + `lease_until` | 重置锁定状态供重新抢占 | 批处理分片任务表 |
| **Saga 挂起恢复** | `saga_state` + `timeout_at` | 推进下一步或逆向补偿 | 跨系统开户长事务表 |
| **增量投影刷新** | `watermark`（时间/游标） | 增量聚合写入读模型汇总表 | 销售漏斗报表、客户画像 |
| **跨系统对账** | 对账窗口 `[t1, t2]` | 双边比对并产出差异/补偿事件 | 合同 vs 计费账户、支付账单 |
| **软删除物理清除** | `deleted_at` | 过冷静期后物理删除或匿名化 | 已注销客户、联系人 PII |

在你的 `modelbase` 中，这些模式在语义层各自保持独立注解（`@ttl`、`@archive`、`@deadline`、`@reconcile` 等），但在底层调度生成层，**全部都可以统一编译映射成 `@job` 交给同一个调度引擎执行**。