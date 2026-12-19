





-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_CommaSeparated_ReportInstanceProductsManufacturers]
	-- Add the parameters for the stored procedure here
	@reportInstanceId bigInt
	AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;



    -- Insert statements for procedure here
	SELECT STUFF ((SELECT DISTINCT CAST(M.manufacturerId as varchar) + ','     from 
	executionReportsInstances as ERI
	Inner JOIN reportSets as RS
	ON RS.reportSetId = ERI.reportSetId
	Inner JOIn campaignsProductsQuestions as CPQ
	On CPQ.reportSetId = RS.reportSetId
	Inner JOIN campaignsProducts as CP
	On CP.campaignProductId = CPQ.campaignProductId
	Inner JOIn products as P
	On P.productId = Cp.productId
	Inner Join brands as B
	On B.brandId = P.brandId
	inner join manufacturers as M
	On M.manufacturerId = B.manufacturerId
	WHERE ERI.reportInstanceId = @reportInstanceId
	FOR XML PATH('')),1,0,'')    as 'Ids' ,
	
	 STUFF ((SELECT DISTINCT CAST(M.manufacturerNameEN as varchar(MAX)) + '   ,   '      from 
	executionReportsInstances as ERI
	Inner JOIN reportSets as RS
	ON RS.reportSetId = ERI.reportSetId
	Inner JOIn campaignsProductsQuestions as CPQ
	On CPQ.reportSetId = RS.reportSetId
	Inner JOIN campaignsProducts as CP
	On CP.campaignProductId = CPQ.campaignProductId
	Inner JOIn products as P
	On P.productId = Cp.productId
	Inner Join brands as B
	On B.brandId = P.brandId
	inner join manufacturers as M
	On M.manufacturerId = B.manufacturerId
	WHERE ERI.reportInstanceId = @reportInstanceId
	FOR XML PATH('')),1,0,'')     as 'Names'
END

GO

