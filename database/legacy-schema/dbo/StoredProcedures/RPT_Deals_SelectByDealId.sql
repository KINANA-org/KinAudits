


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[RPT_Deals_SelectByDealId]
@dealId		int
AS
BEGIN
SELECT        dealId, dealName, dealNameEN, isActive
FROM            deals
Where dealId=@dealId
END

GO

