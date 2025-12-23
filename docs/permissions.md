# 权限点清单（RBAC）

> 说明：系统启动时 `DataInitializer` 会自动创建这些权限并赋予 `ADMIN` 角色（幂等）。

## 基础（遗留/兼容）

- `order:add`：新增订单
- `order:list`：订单列表
- `supplier:add`：新增供应商
- `supplier:list`：供应商列表

## 采购

- `purchase:order:create`：采购订单-创建
- `purchase:order:view`：采购订单-查看
- `purchase:order:list`：采购订单-列表

## 供应商（增强）

- `supplier:fin:create`：供应商档案(增强)-创建
- `supplier:fin:view`：供应商档案(增强)-查看
- `supplier:fin:list`：供应商档案(增强)-列表

## 总账

- `gl:account:list`：总账-科目列表
- `gl:txn:create`：总账-凭证创建
- `gl:txn:view`：总账-凭证查看
- `gl:txn:list`：总账-凭证列表
- `gl:txn:post`：总账-凭证过账

## 采购支付

- `payment:create`：采购支付-创建
- `payment:list`：采购支付-列表

## 客户

- `customer:create`：客户-创建
- `customer:view`：客户-查看
- `customer:list`：客户-列表

## 银行对账

- `bank:statement:create`：银行对账-对账单创建
- `bank:statement:list`：银行对账-对账单列表
- `bank:journal:create`：银行对账-企业日记账创建
- `bank:recon:auto`：银行对账-自动匹配

## 报表

- `report:generate`：报表-生成
- `report:view`：报表-查看

## 税率调整

- `tax:adjust:create`：税率调整-提交
- `tax:adjust:list`：税率调整-列表
- `tax:adjust:approve`：税率调整-审核（approve/reject）
- `tax:adjust:apply`：税率调整-生效执行

## 员工/薪资

- `hr:employee:create`：员工-创建
- `hr:employee:list`：员工-列表
- `hr:salary:config`：薪资-配置
- `hr:salary:view`：薪资-查看
- `hr:salary:pay`：薪资-发放
- `hr:salary:list`：薪资-发放记录









