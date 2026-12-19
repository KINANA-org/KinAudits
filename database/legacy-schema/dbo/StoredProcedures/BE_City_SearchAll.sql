






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_City_SearchAll]

@cityName nvarchar(255) = null

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT * FROM Cities 
	where( @cityName is null or cityName like '%' + @cityName + '%' OR @cityName is null or cityNameEN  LIKE '%' + @cityName + '%' )
	

END

GO

