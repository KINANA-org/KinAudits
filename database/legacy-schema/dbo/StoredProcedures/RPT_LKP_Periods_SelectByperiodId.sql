

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LKP_Periods_SelectByperiodId]
	-- Add the parameters for the stored procedure here
@periodId			int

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
			(periodId = @periodId) And
			(isActive=1)

END

GO

