package com.supermarket.finance.report.service.impl;

import com.baomidou.mybatisplus.core.toolkit.Wrappers;
import com.supermarket.finance.report.entity.*;
import com.supermarket.finance.report.dto.ReportLine;
import com.supermarket.finance.report.mapper.*;
import com.supermarket.finance.report.service.ReportService;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.pdmodel.PDPage;
import org.apache.pdfbox.pdmodel.PDPageContentStream;
import org.apache.pdfbox.pdmodel.common.PDRectangle;
import org.apache.pdfbox.pdmodel.font.PDFont;
import org.apache.pdfbox.pdmodel.font.PDType1Font;
import org.apache.pdfbox.pdmodel.font.PDType0Font;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.LocalDateTime;
import java.time.YearMonth;
import java.time.format.DateTimeFormatter;
import java.util.LinkedList;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;

@Service
public class ReportServiceImpl implements ReportService {

    private static final DateTimeFormatter YM = DateTimeFormatter.ofPattern("yyyyMM");

    private final JdbcTemplate jdbcTemplate;
    private final FinReportMapper reportMapper;
    private final FinIncomeStatementMapper isMapper;
    private final FinBalanceSheetMapper bsMapper;
    private final FinCashFlowStatementMapper cfMapper;
    private final FinReportLogMapper logMapper;

    public ReportServiceImpl(JdbcTemplate jdbcTemplate,
                             FinReportMapper reportMapper,
                             FinIncomeStatementMapper isMapper,
                             FinBalanceSheetMapper bsMapper,
                             FinCashFlowStatementMapper cfMapper,
                             FinReportLogMapper logMapper) {
        this.jdbcTemplate = jdbcTemplate;
        this.reportMapper = reportMapper;
        this.isMapper = isMapper;
        this.bsMapper = bsMapper;
        this.cfMapper = cfMapper;
        this.logMapper = logMapper;
    }

    @Override
    @Transactional
    public FinIncomeStatement generateIncomeStatement(Long bookId, String period, String maker) {
        Long reportId = upsertReport("IS", period, maker);
        DateRange r = dateRange(period);

        BigDecimal revenue = sumBalanceByType(bookId, "REVENUE", r);
        BigDecimal expense = sumBalanceByType(bookId, "EXPENSE", r).add(sumBalanceByType(bookId, "COST", r));
        BigDecimal net = revenue.subtract(expense);

        // 简化：同 period 的旧记录直接逻辑删除再插入（避免唯一约束冲突）
        isMapper.update(null, Wrappers.<FinIncomeStatement>lambdaUpdate()
                .eq(FinIncomeStatement::getPeriod, period)
                .eq(FinIncomeStatement::getIsDeleted, 0)
                .set(FinIncomeStatement::getIsDeleted, 1));

        FinIncomeStatement is = new FinIncomeStatement();
        is.setReportId(reportId);
        is.setPeriod(period);
        is.setRevenue(scale2(revenue));
        is.setExpense(scale2(expense));
        is.setNetProfit(scale2(net));
        is.setCreatedAt(LocalDateTime.now());
        is.setUpdatedAt(LocalDateTime.now());
        is.setIsDeleted(0);
        isMapper.insert(is);

        insertLog(reportId, maker, "GENERATE");
        fillIncomeStatementDetails(is, bookId, period);
        return is;
    }

    @Override
    @Transactional
    public FinBalanceSheet generateBalanceSheet(Long bookId, String period, String maker) {
        Long reportId = upsertReport("BS", period, maker);
        DateRange r = dateRange(period);

        // BS 更接近“期末余额”。这里用“截至期末的累计过账分录余额”作为近似实现。
        // 为了复用 sumBalanceByType，我们把范围改为 [最早, end)
        DateRange untilEnd = new DateRange(LocalDateTime.of(1970, 1, 1, 0, 0), r.endExclusive());
        BigDecimal assets = sumBalanceByType(bookId, "ASSET", untilEnd);
        BigDecimal liabilities = sumBalanceByType(bookId, "LIABILITY", untilEnd);

        // 简化：权益 = 资产 - 负债（确保平衡）
        BigDecimal equity = assets.subtract(liabilities);

        bsMapper.update(null, Wrappers.<FinBalanceSheet>lambdaUpdate()
                .eq(FinBalanceSheet::getPeriod, period)
                .eq(FinBalanceSheet::getIsDeleted, 0)
                .set(FinBalanceSheet::getIsDeleted, 1));

        FinBalanceSheet bs = new FinBalanceSheet();
        bs.setReportId(reportId);
        bs.setPeriod(period);
        bs.setAssets(scale2(assets));
        bs.setLiabilities(scale2(liabilities));
        bs.setEquity(scale2(equity));
        bs.setCreatedAt(LocalDateTime.now());
        bs.setUpdatedAt(LocalDateTime.now());
        bs.setIsDeleted(0);
        bsMapper.insert(bs);

        insertLog(reportId, maker, "GENERATE");
        fillBalanceSheetDetails(bs, bookId, period);
        return bs;
    }

    @Override
    @Transactional
    public FinCashFlowStatement generateCashFlowStatement(Long bookId, String period, String maker) {
        Long reportId = upsertReport("CF", period, maker);

        // 最小可用：现金流三项先给 0（后续会基于现金类科目变动 + 业务分类映射完善）
        BigDecimal operating = BigDecimal.ZERO;
        BigDecimal investing = BigDecimal.ZERO;
        BigDecimal financing = BigDecimal.ZERO;

        cfMapper.update(null, Wrappers.<FinCashFlowStatement>lambdaUpdate()
                .eq(FinCashFlowStatement::getPeriod, period)
                .eq(FinCashFlowStatement::getIsDeleted, 0)
                .set(FinCashFlowStatement::getIsDeleted, 1));

        FinCashFlowStatement cf = new FinCashFlowStatement();
        cf.setReportId(reportId);
        cf.setPeriod(period);
        cf.setOperatingFlow(scale2(operating));
        cf.setInvestingFlow(scale2(investing));
        cf.setFinancingFlow(scale2(financing));
        cf.setCreatedAt(LocalDateTime.now());
        cf.setUpdatedAt(LocalDateTime.now());
        cf.setIsDeleted(0);
        cfMapper.insert(cf);

        insertLog(reportId, maker, "GENERATE");
        fillCashFlowDetails(cf, bookId, period);
        return cf;
    }

    @Override
    public FinIncomeStatement getIncomeStatement(Long bookId, String period) {
        FinIncomeStatement is = isMapper.selectOne(Wrappers.<FinIncomeStatement>lambdaQuery()
                .eq(FinIncomeStatement::getPeriod, period)
                .eq(FinIncomeStatement::getIsDeleted, 0)
                .last("limit 1"));
        if (is != null) {
            fillIncomeStatementDetails(is, bookId, period);
        }
        return is;
    }

    @Override
    public FinBalanceSheet getBalanceSheet(Long bookId, String period) {
        FinBalanceSheet bs = bsMapper.selectOne(Wrappers.<FinBalanceSheet>lambdaQuery()
                .eq(FinBalanceSheet::getPeriod, period)
                .eq(FinBalanceSheet::getIsDeleted, 0)
                .last("limit 1"));
        if (bs != null) {
            fillBalanceSheetDetails(bs, bookId, period);
        }
        return bs;
    }

    @Override
    public FinCashFlowStatement getCashFlowStatement(Long bookId, String period) {
        FinCashFlowStatement cf = cfMapper.selectOne(Wrappers.<FinCashFlowStatement>lambdaQuery()
                .eq(FinCashFlowStatement::getPeriod, period)
                .eq(FinCashFlowStatement::getIsDeleted, 0)
                .last("limit 1"));
        if (cf != null) {
            fillCashFlowDetails(cf, bookId, period);
        }
        return cf;
    }

    @Override
    public byte[] exportReportsPdf(Long bookId, String period, String operatorName) {
        if (period == null || period.isBlank()) throw new IllegalArgumentException("period 不能为空");
        String p = period.trim();

        FinIncomeStatement is = getIncomeStatement(bookId, p);
        FinBalanceSheet bs = getBalanceSheet(bookId, p);
        FinCashFlowStatement cf = getCashFlowStatement(bookId, p);
        if (is == null && bs == null && cf == null) {
            throw new IllegalArgumentException("该期间未生成任何报表，请先点击“生成三张报表”");
        }

        // 记录 EXPORT 日志：该 period 下可能存在 IS/BS/CF 三条 fin_report
        List<FinReport> reports = reportMapper.selectList(Wrappers.<FinReport>lambdaQuery()
                .eq(FinReport::getPeriod, p)
                .eq(FinReport::getIsDeleted, 0));
        for (FinReport r : reports) {
            insertLog(r.getId(), operatorName, "EXPORT");
        }

        try (PDDocument doc = new PDDocument(); ByteArrayOutputStream baos = new ByteArrayOutputStream()) {
            PDFont font = loadChineseFontOrThrow(doc);

            PdfCursor cursor = new PdfCursor(doc, font);
            cursor.writeTitle("财务报表（期间：" + p + "）");
            cursor.writeText("账簿ID：" + (bookId == null ? 1L : bookId));
            cursor.writeBlank();

            if (is != null) {
                cursor.writeSection("一、利润表");
                cursor.writeText("营业收入：" + is.getRevenue());
                cursor.writeText("营业成本+费用：" + is.getExpense());
                cursor.writeText("净利润：" + is.getNetProfit());
                cursor.writeBlank();
                cursor.writeSubSection("收入明细（按科目汇总）");
                cursor.writeLines(renderLines(is.getRevenueLines()));
                cursor.writeBlank();
                cursor.writeSubSection("成本明细（按科目汇总）");
                cursor.writeLines(renderLines(is.getCostLines()));
                cursor.writeBlank();
                cursor.writeSubSection("费用明细（按科目汇总）");
                cursor.writeLines(renderLines(is.getExpenseLines()));
                cursor.writeBlank();
            }

            if (bs != null) {
                cursor.writeSection("二、资产负债表");
                cursor.writeText("资产合计：" + bs.getAssets());
                cursor.writeText("负债合计：" + bs.getLiabilities());
                cursor.writeText("所有者权益合计：" + bs.getEquity());
                if (bs.getCashAndBankBegin() != null) {
                    cursor.writeText("货币资金：期初 " + bs.getCashAndBankBegin()
                            + "，期末 " + bs.getCashAndBankEnd()
                            + "，变动 " + bs.getCashAndBankChange());
                }
                cursor.writeBlank();
                cursor.writeSubSection("资产明细（期末余额，按科目汇总）");
                cursor.writeLines(renderLines(bs.getAssetLines()));
                cursor.writeBlank();
                cursor.writeSubSection("负债明细（期末余额，按科目汇总）");
                cursor.writeLines(renderLines(bs.getLiabilityLines()));
                cursor.writeBlank();
                cursor.writeSubSection("所有者权益明细（期末余额，按科目汇总）");
                cursor.writeLines(renderLines(bs.getEquityLines()));
                cursor.writeBlank();
            }

            if (cf != null) {
                cursor.writeSection("三、现金流量表（简化版）");
                cursor.writeText("经营活动现金流：" + cf.getOperatingFlow());
                cursor.writeText("投资活动现金流：" + cf.getInvestingFlow());
                cursor.writeText("筹资活动现金流：" + cf.getFinancingFlow());
                if (cf.getCashAndBankBegin() != null) {
                    cursor.writeText("货币资金：期初 " + cf.getCashAndBankBegin()
                            + "，期末 " + cf.getCashAndBankEnd()
                            + "，变动 " + cf.getCashAndBankChange());
                }
                cursor.writeBlank();
                cursor.writeText("说明：现金流量表的“经营/投资/筹资”分类映射后续可按业务来源（采购/销售/资产/融资）进一步细化。");
            }

            cursor.close();

            doc.save(baos);
            return baos.toByteArray();
        } catch (IOException e) {
            // 这里避免把二进制异常信息直接抛给前端；保留 cause 方便排查
            throw new RuntimeException("生成 PDF 失败", e);
        }
    }

    private static float writeLine(PDPageContentStream cs,
                                   float x,
                                   float y,
                                   String text,
                                   PDFont font,
                                   float fontSize) throws IOException {
        if (text == null) text = "";
        cs.beginText();
        cs.setFont(font, fontSize);
        cs.newLineAtOffset(x, y);
        cs.showText(text);
        cs.endText();
        return y - (fontSize + 4f);
    }

    private static PDFont loadChineseFontOrThrow(PDDocument doc) throws IOException {
        String fontPath = System.getenv("REPORT_PDF_FONT_PATH");
        if (fontPath == null || fontPath.isBlank()) {
            throw new IllegalArgumentException("PDF 导出需要中文字体文件。请设置环境变量 REPORT_PDF_FONT_PATH，例如：/opt/finance-system/deploy/fonts/NotoSansSC-Regular.otf");
        }
        File f = new File(fontPath.trim());
        if (!f.exists() || !f.isFile()) {
            throw new IllegalArgumentException("PDF 字体文件不存在：" + f.getAbsolutePath() + "。请把字体文件放到服务器 deploy/fonts 并正确挂载/配置 REPORT_PDF_FONT_PATH");
        }
        return PDType0Font.load(doc, f);
    }

    private static List<String> renderLines(List<ReportLine> lines) {
        List<String> out = new ArrayList<>();
        if (lines == null || lines.isEmpty()) {
            out.add("（无数据）");
            return out;
        }
        for (ReportLine l : lines) {
            if (l == null) continue;
            String code = l.getAccountCode() == null ? "" : l.getAccountCode();
            String name = l.getAccountName() == null ? "" : l.getAccountName();
            String amt = l.getAmount() == null ? "0.00" : l.getAmount().toPlainString();
            out.add(code + " " + name + "  " + amt);
        }
        return out;
    }

    /**
     * 极简分页写入器：自动换页，避免明细过多挤在一页里。
     */
    private static class PdfCursor {
        private final PDDocument doc;
        private final PDFont font;
        private PDPage page;
        private PDPageContentStream cs;
        private float y;

        private final float marginLeft = 50f;
        private final float marginTop = 790f;
        private final float marginBottom = 60f;

        PdfCursor(PDDocument doc, PDFont font) throws IOException {
            this.doc = doc;
            this.font = font;
            newPage();
        }

        void writeTitle(String text) throws IOException {
            ensureSpace(22f);
            y = writeLine(cs, marginLeft, y, text, font, 18);
        }

        void writeSection(String text) throws IOException {
            writeBlank();
            ensureSpace(18f);
            y = writeLine(cs, marginLeft, y, text, font, 14);
        }

        void writeSubSection(String text) throws IOException {
            ensureSpace(16f);
            y = writeLine(cs, marginLeft, y, text, font, 12);
        }

        void writeText(String text) throws IOException {
            ensureSpace(14f);
            y = writeLine(cs, marginLeft, y, text, font, 11);
        }

        void writeBlank() throws IOException {
            ensureSpace(14f);
            y -= 10f;
        }

        void writeLines(List<String> lines) throws IOException {
            if (lines == null) return;
            for (String s : lines) {
                // 简单分行：名称过长时拆两行（避免一行太长溢出）
                for (String part : wrap(s, 55)) {
                    writeText(part);
                }
            }
        }

        void close() throws IOException {
            if (cs != null) cs.close();
        }

        private void ensureSpace(float needed) throws IOException {
            if (y - needed < marginBottom) {
                cs.close();
                newPage();
            }
        }

        private void newPage() throws IOException {
            page = new PDPage(PDRectangle.A4);
            doc.addPage(page);
            cs = new PDPageContentStream(doc, page);
            y = marginTop;
        }

        private static List<String> wrap(String s, int maxLen) {
            List<String> parts = new LinkedList<>();
            if (s == null) {
                parts.add("");
                return parts;
            }
            String t = s.trim();
            if (t.length() <= maxLen) {
                parts.add(t);
                return parts;
            }
            int i = 0;
            while (i < t.length()) {
                int j = Math.min(i + maxLen, t.length());
                parts.add(t.substring(i, j));
                i = j;
            }
            return parts;
        }
    }

    private Long upsertReport(String type, String period, String maker) {
        if (maker == null || maker.isBlank()) maker = "system";
        FinReport old = reportMapper.selectOne(Wrappers.<FinReport>lambdaQuery()
                .eq(FinReport::getType, type)
                .eq(FinReport::getPeriod, period)
                .eq(FinReport::getIsDeleted, 0)
                .last("limit 1"));

        if (old != null) {
            old.setMaker(maker);
            old.setGenerateTime(LocalDateTime.now());
            old.setUpdatedAt(LocalDateTime.now());
            reportMapper.updateById(old);
            return old.getId();
        }

        FinReport r = new FinReport();
        r.setType(type);
        r.setPeriod(period);
        r.setMaker(maker);
        r.setGenerateTime(LocalDateTime.now());
        r.setCreatedAt(LocalDateTime.now());
        r.setUpdatedAt(LocalDateTime.now());
        r.setIsDeleted(0);
        reportMapper.insert(r);
        return r.getId();
    }

    private void insertLog(Long reportId, String operatorName, String operation) {
        FinReportLog log = new FinReportLog();
        log.setReportId(reportId);
        log.setOperatorName(operatorName == null ? "system" : operatorName);
        log.setOperateTime(LocalDateTime.now());
        log.setOperation(operation);
        log.setCreatedAt(LocalDateTime.now());
        log.setUpdatedAt(LocalDateTime.now());
        log.setIsDeleted(0);
        logMapper.insert(log);
    }

    private BigDecimal sumBalanceByType(Long bookId, String accountType, DateRange range) {
        String sql = """
                select coalesce(sum(case
                    when s.side = a.normal_side then s.amount
                    else -s.amount
                end), 0)
                from gl_split s
                join gl_txn t on t.id = s.txn_id
                join gl_account a on a.id = s.account_id
                where t.book_id = ?
                  and t.status = 'POSTED'
                  and t.is_deleted = 0
                  and s.is_deleted = 0
                  and a.is_deleted = 0
                  and a.type = ?
                  and t.txn_date >= ?
                  and t.txn_date < ?
                """;
        Map<String, Object> row = jdbcTemplate.queryForMap(sql, bookId, accountType, range.startInclusive(), range.endExclusive());
        Object v = row.values().iterator().next();
        return new BigDecimal(v.toString());
    }

    private List<ReportLine> sumByAccount(Long bookId, String accountType, DateRange range) {
        String sql = """
                select a.code as account_code,
                       a.name as account_name,
                       a.type as account_type,
                       coalesce(sum(case
                           when s.side = a.normal_side then s.amount
                           else -s.amount
                       end), 0) as amount
                from gl_split s
                join gl_txn t on t.id = s.txn_id
                join gl_account a on a.id = s.account_id
                where t.book_id = ?
                  and t.status = 'POSTED'
                  and t.is_deleted = 0
                  and s.is_deleted = 0
                  and a.is_deleted = 0
                  and a.type = ?
                  and t.txn_date >= ?
                  and t.txn_date < ?
                group by a.code, a.name, a.type
                having abs(amount) > 0.000001
                order by a.code
                """;
        return jdbcTemplate.query(sql,
                (rs, rowNum) -> {
                    ReportLine l = new ReportLine();
                    l.setAccountCode(rs.getString("account_code"));
                    l.setAccountName(rs.getString("account_name"));
                    l.setAccountType(rs.getString("account_type"));
                    l.setAmount(scale2(rs.getBigDecimal("amount")));
                    return l;
                },
                bookId, accountType, range.startInclusive(), range.endExclusive());
    }

    private BigDecimal sumCashAndBankUntil(Long bookId, LocalDateTime endExclusive) {
        // 货币资金：1001 库存现金、1002 银行存款、1012 其他货币资金（允许细分子科目）
        String sql = """
                select coalesce(sum(case
                    when s.side = a.normal_side then s.amount
                    else -s.amount
                end), 0)
                from gl_split s
                join gl_txn t on t.id = s.txn_id
                join gl_account a on a.id = s.account_id
                where t.book_id = ?
                  and t.status = 'POSTED'
                  and t.is_deleted = 0
                  and s.is_deleted = 0
                  and a.is_deleted = 0
                  and (a.code like '1001%' or a.code like '1002%' or a.code like '1012%')
                  and t.txn_date >= ?
                  and t.txn_date < ?
                """;
        Map<String, Object> row = jdbcTemplate.queryForMap(sql, bookId,
                LocalDateTime.of(1970, 1, 1, 0, 0),
                endExclusive);
        Object v = row.values().iterator().next();
        return new BigDecimal(v.toString());
    }

    private void fillIncomeStatementDetails(FinIncomeStatement is, Long bookId, String period) {
        if (is == null) return;
        if (bookId == null) bookId = 1L;
        DateRange r = dateRange(period);
        is.setRevenueLines(sumByAccount(bookId, "REVENUE", r));
        is.setCostLines(sumByAccount(bookId, "COST", r));
        is.setExpenseLines(sumByAccount(bookId, "EXPENSE", r));
    }

    private void fillBalanceSheetDetails(FinBalanceSheet bs, Long bookId, String period) {
        if (bs == null) return;
        if (bookId == null) bookId = 1L;
        DateRange r = dateRange(period);
        DateRange untilStart = new DateRange(LocalDateTime.of(1970, 1, 1, 0, 0), r.startInclusive());
        DateRange untilEnd = new DateRange(LocalDateTime.of(1970, 1, 1, 0, 0), r.endExclusive());

        bs.setAssetLines(sumByAccount(bookId, "ASSET", untilEnd));
        bs.setLiabilityLines(sumByAccount(bookId, "LIABILITY", untilEnd));

        List<ReportLine> equityLines = new ArrayList<>(sumByAccount(bookId, "EQUITY", untilEnd));
        BigDecimal assets = scale2(sumBalanceByType(bookId, "ASSET", untilEnd));
        BigDecimal liabilities = scale2(sumBalanceByType(bookId, "LIABILITY", untilEnd));
        BigDecimal equityByType = scale2(sumBalanceByType(bookId, "EQUITY", untilEnd));
        BigDecimal shouldEquity = scale2(assets.subtract(liabilities));
        BigDecimal plug = scale2(shouldEquity.subtract(equityByType));
        if (plug.compareTo(BigDecimal.ZERO) != 0) {
            ReportLine p = new ReportLine();
            p.setAccountCode("9999");
            p.setAccountName("未分配利润（自动平衡）");
            p.setAccountType("EQUITY");
            p.setAmount(plug);
            equityLines.add(p);
        }
        bs.setEquityLines(equityLines);

        // 货币资金（期初/期末/变动）
        BigDecimal cashBegin = scale2(sumCashAndBankUntil(bookId, untilStart.endExclusive()));
        BigDecimal cashEnd = scale2(sumCashAndBankUntil(bookId, untilEnd.endExclusive()));
        bs.setCashAndBankBegin(cashBegin);
        bs.setCashAndBankEnd(cashEnd);
        bs.setCashAndBankChange(scale2(cashEnd.subtract(cashBegin)));
    }

    private void fillCashFlowDetails(FinCashFlowStatement cf, Long bookId, String period) {
        if (cf == null) return;
        if (bookId == null) bookId = 1L;
        DateRange r = dateRange(period);
        BigDecimal cashBegin = scale2(sumCashAndBankUntil(bookId, r.startInclusive()));
        BigDecimal cashEnd = scale2(sumCashAndBankUntil(bookId, r.endExclusive()));
        cf.setCashAndBankBegin(cashBegin);
        cf.setCashAndBankEnd(cashEnd);
        cf.setCashAndBankChange(scale2(cashEnd.subtract(cashBegin)));
    }

    private static DateRange dateRange(String period) {
        if (period == null || period.isBlank()) throw new IllegalArgumentException("period 不能为空");
        YearMonth ym = YearMonth.parse(period, YM);
        LocalDateTime start = ym.atDay(1).atStartOfDay();
        LocalDateTime end = ym.plusMonths(1).atDay(1).atStartOfDay();
        return new DateRange(start, end);
    }

    private static BigDecimal scale2(BigDecimal v) {
        if (v == null) return BigDecimal.ZERO.setScale(2, RoundingMode.HALF_UP);
        return v.setScale(2, RoundingMode.HALF_UP);
    }

    private record DateRange(LocalDateTime startInclusive, LocalDateTime endExclusive) {}
}





