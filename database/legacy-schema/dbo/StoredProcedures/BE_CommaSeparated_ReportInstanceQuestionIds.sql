





-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_CommaSeparated_ReportInstanceQuestionIds]
	-- Add the parameters for the stored procedure here
	@reportInstanceId bigInt
	AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;



    -- Insert statements for procedure here
	SELECT STUFF ((SELECT DISTINCT   CAST(RQ.questionId as varchar) +','       from 
	executionReportsInstances as ERI
	Inner JOIN reportSets as RS
	ON RS.reportSetId = ERI.reportSetId
	Inner Join surveysReports as SR 
	ON SR.surveyReportId = RS.surveyReportId
	Inner JOIN reports as R
	On R.reportId = SR.reportId
	Inner JOin reportsQuestions as RQ
	On RQ.reportId = SR.reportId
	WHERE ERI.reportInstanceId = @reportInstanceId
	FOR XML PATH('')),1,0,'')    as 'Ids' ,
	
	 STUFF ((SELECT ''
	FOR XML PATH('')),1,0,'')     as 'Names'
END

GO

