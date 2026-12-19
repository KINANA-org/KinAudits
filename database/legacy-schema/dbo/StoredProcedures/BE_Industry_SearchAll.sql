






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Industry_SearchAll]

@indusrtyName nvarchar(255) = null

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT * FROM industries 
	where( @indusrtyName is null or industryName like '%' + @indusrtyName + '%' OR @indusrtyName is null or industryNameEN  LIKE '%' + @indusrtyName + '%' )
	

END

GO

