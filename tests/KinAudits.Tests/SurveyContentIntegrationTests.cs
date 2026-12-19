using Microsoft.Data.SqlClient;
using Microsoft.EntityFrameworkCore;
using KinAudits.Application.Common;
using KinAudits.Application.Surveys;
using KinAudits.Infrastructure.Persistence;

namespace KinAudits.Tests;

/// <summary>Choice lists and questions against the restored legacy sandbox. Cleans up after itself.</summary>
public sealed class SurveyContentIntegrationTests
{
    private static readonly string Cs = Environment.GetEnvironmentVariable("RETAILAUDIT_TEST_DB")
        ?? "Server=.;Database=RetailAudit_Legacy;Integrated Security=true;TrustServerCertificate=true;MultipleActiveResultSets=true";

    private const string Tag = "ZZ-TEST";

    private static KinAuditsDbContext NewContext() => new(new DbContextOptionsBuilder<KinAuditsDbContext>().UseSqlServer(Cs).Options);
    private static SurveyContentService NewService(KinAuditsDbContext db) => new(db);

    private static async Task<bool> CanConnectAsync()
    {
        try { await using var c = new SqlConnection(Cs + ";Connect Timeout=3"); await c.OpenAsync(); return true; }
        catch { return false; }
    }

    [Fact]
    public async Task Choice_lists_and_questions_apply_the_rules()
    {
        if (!await CanConnectAsync()) return;
        await CleanupAsync();
        var ct = CancellationToken.None;
        var reportsBefore = await ScalarAsync<int>("SELECT COUNT(*) FROM reports");

        try
        {
            // ---------------- choice lists
            await using (var db = NewContext())
            {
                var svc = NewService(db);
                // MD-240: at least two choices
                var one = new ChoiceListRequest($"{Tag} قائمة", $"{Tag} list", null, [new(null, "أ", "A")]);
                var v = await Assert.ThrowsAsync<RequestValidationException>(() => svc.CreateChoiceListAsync(one, ct));
                Assert.Contains("choices", v.Errors.Keys);
                // English columns are varchar
                v = await Assert.ThrowsAsync<RequestValidationException>(() => svc.CreateChoiceListAsync(one with { NameEn = "عربي", Choices = [new(null, "أ", "A"), new(null, "ب", "B")] }, ct));
                Assert.Contains("nameEn", v.Errors.Keys);

                // System lists are locked (MD-242, D-23)
                await Assert.ThrowsAsync<BusinessRuleException>(() => svc.UpdateChoiceListAsync(1, new ChoiceListRequest("x", "x", null, [new(null, "a", "a"), new(null, "b", "b")]), ct));
                await Assert.ThrowsAsync<BusinessRuleException>(() => svc.DeleteChoiceListAsync(1, ct));
                await Assert.ThrowsAsync<BusinessRuleException>(() => svc.SetChoiceListActiveAsync(1, false, ct));
            }

            long listId;
            await using (var db = NewContext())
            {
                listId = await NewService(db).CreateChoiceListAsync(new ChoiceListRequest($"{Tag} قائمة", $"{Tag} list", " ملاحظة ",
                    [new(null, "منخفض", "Low"), new(null, "عالي", "High"), new(null, "عشرة", "10")]), ct);
            }
            await using (var db = NewContext())
            {
                var svc = NewService(db);
                var detail = await svc.GetChoiceListAsync(listId, ct);
                Assert.Equal(["Low", "High", "10"], detail.Choices.Select(c => c.TextEn));
                Assert.Equal("10", await ScalarAsync<string>($"SELECT choiceValue FROM choices WHERE choiceListId = {listId} AND choiceTextEN = '10'")); // MD-244
                Assert.Equal(0, await ScalarAsync<int>($"SELECT COUNT(*) FROM choices WHERE choiceListId = {listId} AND choiceValue IS NOT NULL AND choiceTextEN <> '10'"));

                // reorder, edit one, remove one, add one → orders renumbered 1..n (D-23)
                var low = detail.Choices[0]; var high = detail.Choices[1];
                await svc.UpdateChoiceListAsync(listId, new ChoiceListRequest($"{Tag} قائمة", $"{Tag} list", null,
                    [high with { TextEn = "Very high" }, new(null, "متوسط", "Medium"), low]), ct);
            }
            await using (var db = NewContext())
            {
                var detail = await NewService(db).GetChoiceListAsync(listId, ct);
                Assert.Equal(["Very high", "Medium", "Low"], detail.Choices.Select(c => c.TextEn));
                Assert.Equal("3|1|3", await ScalarAsync<string>($"SELECT CONCAT(COUNT(DISTINCT choiceOrder), '|', MIN(choiceOrder), '|', MAX(choiceOrder)) FROM choices WHERE choiceListId = {listId}"));
            }

            // ---------------- questions: validation (MD-250/251/253)
            await using (var db = NewContext())
            {
                var svc = NewService(db);
                var bad = new QuestionRequest("", "", "", 1, 1, null, null, [], false, null);
                var v = await Assert.ThrowsAsync<RequestValidationException>(() => svc.CreateQuestionAsync(bad, ct));
                Assert.Contains("text", v.Errors.Keys);
                Assert.Contains("shortText", v.Errors.Keys);
                Assert.Contains("choiceListId", v.Errors.Keys); // multiple choice needs a list
                Assert.Contains("surveyIds", v.Errors.Keys);
                var cooler = new QuestionRequest($"{Tag} س", $"{Tag} q", "مختصر", 3, 2, null, null, [1, 3], true, null);
                v = await Assert.ThrowsAsync<RequestValidationException>(() => svc.CreateQuestionAsync(cooler, ct));
                Assert.Contains("isCooler", v.Errors.Keys);
            }

            // ---------------- create: Yes/No forces list 1 and format 1; default report and links (MD-251/254)
            long qId;
            await using (var db = NewContext())
            {
                qId = await NewService(db).CreateQuestionAsync(
                    new QuestionRequest($"{Tag} هل يوجد؟", $"{Tag} Is there?", "يوجد", 2, 3, 8, null, [1], true, null), ct);
            }
            Assert.Equal("1|1|0|0", await ScalarAsync<string>(
                $"SELECT CONCAT(choiceListId, '|', answerFormatId, '|', CAST(isVisitLog AS int), '|', CAST(isAppRecord AS int)) FROM questions WHERE questionId = {qId}"));
            Assert.Equal(1, await ScalarAsync<int>($"SELECT COUNT(*) FROM reportsQuestions rq JOIN reports r ON r.reportId = rq.reportId WHERE rq.questionId = {qId} AND r.isDefault = 1 AND r.reportTypeId = 2"));
            Assert.Equal(1, await ScalarAsync<int>($"SELECT COUNT(*) FROM surveysQuestions WHERE questionId = {qId} AND surveyId = 1 AND isCoolerQuestion = 1"));
            Assert.Equal(1, await ScalarAsync<int>($"SELECT COUNT(*) FROM surveysReports sr JOIN reportsQuestions rq ON rq.reportId = sr.reportId WHERE rq.questionId = {qId} AND sr.isCoolerReport = 1"));

            // ---------------- update (MD-256/257, D-22)
            long q2;
            await using (var db = NewContext())
            {
                var svc = NewService(db);
                await Assert.ThrowsAsync<BusinessRuleException>(() => svc.UpdateQuestionAsync(qId,
                    new QuestionRequest($"{Tag} هل يوجد؟", $"{Tag} Is there?", "يوجد", 3, 1, null, null, [1], true, null), ct)); // type change
                await Assert.ThrowsAsync<BusinessRuleException>(() => svc.UpdateQuestionAsync(qId,
                    new QuestionRequest($"{Tag} هل يوجد؟", $"{Tag} Is there?", "يوجد", 2, 1, 1, null, [1, 3], false, null), ct)); // cooler surveys locked (MD-256)

                q2 = await svc.CreateQuestionAsync(new QuestionRequest($"{Tag} اختيار", $"{Tag} choice", "اختيار", 1, 1, listId, qId, [3], false, null), ct);
            }
            await using (var db = NewContext())
            {
                var svc = NewService(db);
                await Assert.ThrowsAsync<BusinessRuleException>(() => svc.UpdateQuestionAsync(q2,
                    new QuestionRequest($"{Tag} اختيار", $"{Tag} choice", "اختيار", 1, 1, listId, qId, [4], false, null), ct)); // unlink 3
                await svc.UpdateQuestionAsync(q2, new QuestionRequest($"{Tag} اختيار 2", $"{Tag} choice 2", "اختيار", 1, 1, listId, qId, [3, 4], false, null, false), ct);
                var d = await svc.GetQuestionAsync(q2, ct);
                Assert.Equal([3L, 4L], d.SurveyIds);
                Assert.False(d.IsActive);
                Assert.Equal(2, await ScalarAsync<int>($"SELECT COUNT(*) FROM surveysReports sr JOIN reportsQuestions rq ON rq.reportId = sr.reportId WHERE rq.questionId = {q2}"));

                // D-22: editing a system question keeps its flags (a test question is marked as a system one)
                await ExecAsync($"UPDATE questions SET isAppRecord = 1, isVisitLog = 1 WHERE questionId = {q2}");
                await svc.UpdateQuestionAsync(q2, new QuestionRequest($"{Tag} اختيار 3", $"{Tag} choice 3", "اختيار", 1, 1, listId, qId, [3, 4], false, null, false), ct);
                Assert.Equal("1|1", await ScalarAsync<string>($"SELECT CONCAT(CAST(isAppRecord AS int), '|', CAST(isVisitLog AS int)) FROM questions WHERE questionId = {q2}"));
                await using (var fresh = NewContext())
                    await Assert.ThrowsAsync<BusinessRuleException>(() => NewService(fresh).DeleteQuestionAsync(q2, ct)); // MD-259
                await ExecAsync($"UPDATE questions SET isAppRecord = 0, isVisitLog = 0 WHERE questionId = {q2}");

                // MD-248: list in use → delete refused; MD-260: dependency → delete refused
                await Assert.ThrowsAsync<ConflictException>(() => svc.DeleteChoiceListAsync(listId, ct));
                await Assert.ThrowsAsync<ConflictException>(() => svc.DeleteQuestionAsync(qId, ct));
            }

            // a question with answers cannot be deleted
            var answered = await ScalarAsync<long>("SELECT TOP 1 mq.questionId FROM manufacturersSurveys ms JOIN manufacturersQuestions mq ON mq.surveyQuestionId = ms.surveyQuestionId JOIN questions q ON q.questionId = mq.questionId WHERE ISNULL(q.isAppRecord, 0) = 0");
            await using (var db = NewContext())
                await Assert.ThrowsAsync<ConflictException>(() => NewService(db).DeleteQuestionAsync(answered, ct));

            // ---------------- delete: only the question's own reports (D-21)
            await using (var db = NewContext())
            {
                var svc = NewService(db);
                await svc.DeleteQuestionAsync(q2, ct);
                await svc.DeleteQuestionAsync(qId, ct);
                await svc.DeleteChoiceListAsync(listId, ct);
            }
            Assert.Equal(reportsBefore, await ScalarAsync<int>("SELECT COUNT(*) FROM reports"));
            Assert.Equal(0, await ScalarAsync<int>($"SELECT COUNT(*) FROM questions WHERE questionTextEN LIKE '{Tag}%'"));
        }
        finally
        {
            await CleanupAsync();
        }
    }

    private static async Task<T> ScalarAsync<T>(string sql)
    {
        await using var cn = new SqlConnection(Cs);
        await cn.OpenAsync();
        var value = await new SqlCommand(sql, cn).ExecuteScalarAsync();
        if (value is null or DBNull) throw new InvalidOperationException("No value for: " + sql);
        return (T)Convert.ChangeType(value, typeof(T));
    }

    private static async Task ExecAsync(string sql)
    {
        await using var cn = new SqlConnection(Cs);
        await cn.OpenAsync();
        await new SqlCommand(sql, cn).ExecuteNonQueryAsync();
    }

    private static async Task CleanupAsync()
    {
        await using var cn = new SqlConnection(Cs);
        await cn.OpenAsync();
        await new SqlCommand($"""
            DECLARE @q TABLE (id bigint);
            INSERT @q SELECT questionId FROM questions WHERE questionTextEN LIKE '{Tag}%';
            DECLARE @r TABLE (id bigint);
            INSERT @r SELECT reportId FROM reportsQuestions WHERE questionId IN (SELECT id FROM @q);
            UPDATE questions SET dependQuestionId = NULL WHERE dependQuestionId IN (SELECT id FROM @q);
            DELETE FROM questions WHERE questionId IN (SELECT id FROM @q);
            DELETE FROM reports WHERE reportId IN (SELECT id FROM @r) AND NOT EXISTS (SELECT 1 FROM reportsQuestions rq WHERE rq.reportId = reports.reportId);
            DELETE FROM choiceLists WHERE choiceListNameEN LIKE '{Tag}%';
            """, cn).ExecuteNonQueryAsync();
    }
}
