





-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_CommaSeparated_ReportInstanceBrands]
	-- Add the parameters for the stored procedure here
	@reportInstanceId bigInt
	AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;



    -- Insert statements for procedure here
	SELECT STUFF ((SELECT DISTINCT CAST(B.brandId as varchar) + ','      from 
	executionReportsInstances as ERI
	Inner JOIN reportSets as RS
	ON RS.reportSetId = ERI.reportSetId
	Inner JOIn campaignsBrandsQuestions as CBQ
	On CBQ.reportSetId = RS.reportSetId
	Inner JOIN campaignsBrands as CB
	On CB.campaignBrandId = CBQ.campaignBrandId
	Inner JOIn brands as B
	On B.brandId = CB.brandId
	WHERE ERI.reportInstanceId = @reportInstanceId
	FOR XML PATH('')),1,0,'')    as 'Ids' ,
	
	 STUFF ((SELECT DISTINCT CAST(B.brandNameEN  as varchar(MAX)) + '   ,   '      from 
	executionReportsInstances as ERI
	Inner JOIN reportSets as RS
	ON RS.reportSetId = ERI.reportSetId
	Inner JOIn campaignsBrandsQuestions as CBQ
	On CBQ.reportSetId = RS.reportSetId
	Inner JOIN campaignsBrands as CB
	On CB.campaignBrandId = CBQ.campaignBrandId
	Inner JOIn brands as B
	On B.brandId = CB.brandId
	WHERE ERI.reportInstanceId = @reportInstanceId
	FOR XML PATH('')),1,0,'')     as 'Names'
END

GO

