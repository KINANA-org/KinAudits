


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_Deals_SelectAll]
AS
BEGIN
SELECT        dealId, dealName, dealNameEN, isActive
FROM            deals
order by dealId desc
END

GO

