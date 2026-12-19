


-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LK_OutletTypes_SelectAll]

AS
BEGIN
SELECT        outletTypeId, outletTypeName, outletTypeNameEN
FROM            outletTypes
WHERE        (isActive = 1)

END

GO

