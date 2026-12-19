





-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_CommaSeparated_ReportInstanceManufacturers]
	-- Add the parameters for the stored procedure here
	@reportInstanceId bigInt
	AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;



    -- Insert statements for procedure here
	SELECT STUFF ((SELECT DISTINCT CAST(M.manufacturerId as varchar) + ','      from 
	executionReportsInstances as ERI
	Inner JOIN reportSets as RS
	ON RS.reportSetId = ERI.reportSetId
	Inner JOIn campaignsManufacturersQuestions as CMQ
	On CMQ.reportSetId = RS.reportSetId
	Inner JOIN campaignsManufacturers as CM
	On CM.campaignManufacturerId = CMQ.campaignManufacturerId
	Inner JOIn manufacturers as M
	On M.manufacturerId = CM.manufacturerId
	WHERE ERI.reportInstanceId = @reportInstanceId
	FOR XML PATH('')),1,0,'')    as 'Ids' ,
	
	 STUFF ((SELECT  DISTINCT M.manufacturerNameEN + '   ,   '      from 
	executionReportsInstances as ERI
	Inner JOIN reportSets as RS
	ON RS.reportSetId = ERI.reportSetId
	Inner JOIn campaignsManufacturersQuestions as CMQ
	On CMQ.reportSetId = RS.reportSetId
	Inner JOIN campaignsManufacturers as CM
	On CM.campaignManufacturerId = CMQ.campaignManufacturerId
	Inner JOIn manufacturers as M
	On M.manufacturerId = CM.manufacturerId
	WHERE ERI.reportInstanceId = @reportInstanceId
	FOR XML PATH('')),1,0,'')    as 'Names'
END

GO

