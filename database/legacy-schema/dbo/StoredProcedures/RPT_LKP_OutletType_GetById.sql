

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LKP_OutletType_GetById]
@outletTypeId			int
AS
BEGIN
SELECT        outletTypeId, outletTypeName, outletTypeNameEN
FROM            outletTypes
Where outletTypes.outletTypeId=@outletTypeId
END

GO

