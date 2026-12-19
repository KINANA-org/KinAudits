-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[MOB_ManuSurv_SelectManufacturers]
	-- Add the parameters for the stored procedure here
	 @visitId bigint
    
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT       DISTINCT manufacturers.manufacturerId, manufacturers.manufacturerName, manufacturers.manufacturerNameEN, manufacturers.logoImgPath, manufacturers.isProvideCoolers, 
                         manufacturers.isActive, manufacturers.remarks
FROM            manufacturers 
                        
						 inner join campaignsManufacturers on campaignsManufacturers.manufacturerId=manufacturers.manufacturerId
						 inner join campaignsVisits on campaignsVisits.campaignId=campaignsManufacturers.campaignId
						 inner join campaignsManufacturersQuestions on campaignsManufacturersQuestions.campaignManufacturerId=campaignsManufacturers.campaignManufacturerId
WHERE        (manufacturers.isActive = 'true') and campaignsVisits.visitId=@visitId

END

GO

