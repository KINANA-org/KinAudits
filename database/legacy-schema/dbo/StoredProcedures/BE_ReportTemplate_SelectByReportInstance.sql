





-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_ReportTemplate_SelectByReportInstance] 
	-- Add the parameters for the stored procedure here
	@ReportInstanceId bigInt
	AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	
	
	SELECT RT.* from executionReportsInstances as ERI
	Inner join executions as E
	On E.executionId = ERI.executionId
	Inner JOin reportSets as RS
	On RS.reportSetId = ERI.reportSetId
	Inner JOIN surveysReports as SR
	On SR.surveyReportId = RS.surveyReportId 
	Inner JOIN reports as R
	On R.reportId = SR.reportId 
	Inner JOIN reportTemplates as RT
	On R.reportTypeId = RT.reportTypeId and RS.surveyId = RT.surveyId
	Inner JOIN reportTemplatesPresentations as RTP
	On RTP.presentationFormId = RS.presentationFormId 
	and RTP.reportTemplateId= RT.reportTemplateId
	WHERE ERI.reportInstanceId = @ReportInstanceId
	

END

GO

