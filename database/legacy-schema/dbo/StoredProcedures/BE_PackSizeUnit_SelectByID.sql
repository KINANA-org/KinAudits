






create PROCEDURE [dbo].[BE_PackSizeUnit_SelectByID]

@sizeUnitId bigint
AS
	SET NOCOUNT ON;
SELECT        packSizeUnits.*
FROM            packSizeUnits where  sizeUnitId = @sizeUnitId

GO

