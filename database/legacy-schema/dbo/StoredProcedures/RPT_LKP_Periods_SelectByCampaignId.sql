

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LKP_Periods_SelectByCampaignId]
	-- Add the parameters for the stored procedure here
@campaignId			int

AS
BEGIN

SELECT        
			periodId, 
			periodName, 
			periodNameEN, 
			campaignId, 
			fromDate, 
			toDate, 
			isPublished, 
			publishNotes, 
			isActive, 
			remarks
FROM            
			periods
WHERE        
			(campaignId = @campaignId) And
			(isActive=1)

END

GO

