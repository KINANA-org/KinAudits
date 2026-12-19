






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Manufacturer_Search]

@manufacturerName nvarchar(255) = null,
@isActive bit  =1
--@provideCoolers bit =Null

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT * FROM manufacturers 
	where
	( @manufacturerName is null or manufacturerName like '%' + @manufacturerName + '%' OR @manufacturerName is null or manufacturerNameEN  LIKE '%' + @manufacturerName + '%' )
	--AND (@provideCoolers IS NULL OR isProvideCoolers = @provideCoolers)
	AND  manufacturers.isActive = @isActive

END

GO

