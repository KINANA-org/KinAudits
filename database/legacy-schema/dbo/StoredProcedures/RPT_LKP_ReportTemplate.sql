

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LKP_ReportTemplate]

@reportId		int,
@presentationFormId	int,
@surveyId		int
AS
BEGIN

SELECT        reports.reportId, reportTemplates.reportTemplateId, reportTemplates.reportTemplateKey, reportTemplatesPresentations.presentationFormId
FROM            reportTemplates INNER JOIN
                         reportTypes ON reportTemplates.reportTypeId = reportTypes.reportTypeId INNER JOIN
                         reports ON reportTypes.reportTypeId = reports.reportTypeId INNER JOIN
                         reportTemplatesPresentations ON reportTemplates.reportTemplateId = reportTemplatesPresentations.reportTemplateId
WHERE        (reports.reportId = @reportId) AND (reportTemplatesPresentations.presentationFormId = @presentationFormId) And(reportTemplates.surveyId=@surveyId)
END

GO

