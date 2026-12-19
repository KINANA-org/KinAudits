






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_PackType_SearchByName] 

@packTypeName nvarchar(255) = null

AS
BEGIN
	SET NOCOUNT ON;
SELECT     * from packTypes where

(@packTypeName IS NULL OR packTypeName LIKE '%' + @packTypeName + '%' OR @packTypeName IS NULL OR packTypeNameEN LIKE '%' + @packTypeName + '%' )


End

GO

