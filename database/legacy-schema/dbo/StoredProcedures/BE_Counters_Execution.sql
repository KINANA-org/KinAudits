






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Counters_Execution] 
@ExecutionId bigInt
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	Select COUNT(RS.reportSetId) 'ReportSetCount',COUNT(DISTINCT RS.presentationFormId) 'PresentationFormatCount'
	from executions as E
    inner join campaigns as C
	on C.campaignId = E.campaignId
	inner join reportSets as RS
	on RS.campaignId = C.campaignId
	WHERE E.executionId = @ExecutionId
END

GO

