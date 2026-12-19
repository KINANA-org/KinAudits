






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_City_Search]

@cityName nvarchar(255) = null,
@isActive  bit = 1

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT * FROM Cities 
	where( @cityName is null or cityName like '%' + @cityName + '%' OR @cityName is null or cityNameEN  LIKE '%' + @cityName + '%' )
	AND cities.isActive =  @isActive

END

GO

