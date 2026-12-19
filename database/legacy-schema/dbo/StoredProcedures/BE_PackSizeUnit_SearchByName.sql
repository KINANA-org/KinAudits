






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_PackSizeUnit_SearchByName] 

@sizeUnitName nvarchar(255) = null

AS
BEGIN
	SET NOCOUNT ON;
SELECT     * from packSizeUnits where

(@sizeUnitName IS NULL OR sizeUnitName LIKE '%' + @sizeUnitName + '%' OR @sizeUnitName IS NULL OR sizeUnitNameEN LIKE '%' + @sizeUnitName + '%' )


End

GO

