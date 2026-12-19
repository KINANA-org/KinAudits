






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Industry_Search]

@indusrtyName nvarchar(255) = null,
@isActive bit  = 1

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT * FROM industries 
	where( @indusrtyName is null or industryName like '%' + @indusrtyName + '%' OR @indusrtyName is null or industryNameEN  LIKE '%' + @indusrtyName + '%' )
	AND industries.isActive = @isActive

END

GO

