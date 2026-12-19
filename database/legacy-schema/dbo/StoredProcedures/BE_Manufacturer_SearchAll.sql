






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Manufacturer_SearchAll]

@manufacturerName nvarchar(255) = null

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT * FROM manufacturers 
	where
	( @manufacturerName is null or manufacturerName like '%' + @manufacturerName + '%' OR @manufacturerName is null or manufacturerNameEN  LIKE '%' + @manufacturerName + '%' )
	--AND (@provideCoolers IS NULL OR isProvideCoolers = @provideCoolers)
	

END

GO

