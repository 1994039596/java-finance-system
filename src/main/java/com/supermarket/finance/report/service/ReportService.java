package com.supermarket.finance.report.service;

import com.supermarket.finance.report.entity.FinBalanceSheet;
import com.supermarket.finance.report.entity.FinCashFlowStatement;
import com.supermarket.finance.report.entity.FinIncomeStatement;

public interface ReportService {
    FinIncomeStatement generateIncomeStatement(Long bookId, String period, String maker);
    FinBalanceSheet generateBalanceSheet(Long bookId, String period, String maker);
    FinCashFlowStatement generateCashFlowStatement(Long bookId, String period, String maker);

    FinIncomeStatement getIncomeStatement(Long bookId, String period);
    FinBalanceSheet getBalanceSheet(Long bookId, String period);
    FinCashFlowStatement getCashFlowStatement(Long bookId, String period);

    /**
     * 导出指定期间的报表 PDF（包含 IS/BS/CF 三部分；若某部分不存在则跳过）
     */
    byte[] exportReportsPdf(Long bookId, String period, String operatorName);
}





